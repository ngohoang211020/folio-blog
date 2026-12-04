---
title: "Thiết kế Distributed Rate Limiter với Redis và Lua Script"
excerpt: "Phân tích kiến trúc Token Bucket phân tán, khắc phục Race Condition bằng Lua script nguyên tử trên Redis và chiến lược Fail-Open trong hệ thống Java Spring Boot."
category: backend
tags:
  - redis
  - lua
  - rate-limiter
  - distributed-systems
  - vietnamese
coverImage: /api/media/images/system-architecture-sample.svg
status: published
lang: vi
translationSlug: designing-distributed-rate-limiter
createdAt: "2026-12-03T10:30:00.000Z"
updatedAt: "2026-12-04T08:00:00.000Z"
---

## Tại sao Rate Limiter phân tán lại khó?

Khi hệ thống backend chỉ chạy trên một instance duy nhất, việc giới hạn request bằng `ConcurrentHashMap` hay `AtomicLong` rất đơn giản. Tuy nhiên, ngay khi chúng ta scale ngang ra nhiều node phía sau Load Balancer, trạng thái bộ đếm trong RAM của từng node bị tách rời.

Nếu thực hiện hai lệnh Redis rời rạc (`GET` rồi `SET`), hệ thống sẽ gặp **Race Condition** khi hàng trăm request đến cùng một millisecond — nhiều luồng cùng đọc một giá trị `tokens` cũ và cho phép vượt ngưỡng.

> [!IMPORTANT]
> Trong hệ thống phân tán, thao tác **kiểm tra token còn lại** và **trừ token** phải diễn ra trong cùng một bước nguyên tử (*atomic*). Redis bảo đảm mỗi **Lua Script** thực thi đơn luồng hoàn toàn trên shard của nó mà không bị xen ngang.

---

## Kiến trúc Token Bucket với Redis + Lua

```mermaid
sequenceDiagram
    participant C as "Client (Mobile / Web)"
    participant GW as "API Gateway (Spring Boot)"
    participant R as "Redis Cluster (Lua Atomic)"
    participant S as "Order Microservice"

    C->>GW: "GET /api/v1/orders"
    GW->>R: "EVALSHA rate_limit.lua (key, now_ms, capacity, rate)"
    alt "Con token (tokens >= 1)"
        R-->>GW: "{1, remaining_tokens}"
        GW->>S: "Forward Request"
        S-->>C: "200 OK"
    else "Het token (tokens < 1)"
        R-->>GW: "{0, retry_after_ms}"
        GW-->>C: "429 Too Many Requests + Retry-After"
    end
```

---

## Lua Script nguyên tử (Atomic Token Bucket)

Thay vì dùng cron job để nạp lại token định kỳ (tốn I/O và dễ lệch pha), ta tính toán lượng token được nạp thêm **theo thời gian thực (*lazy refill*)** ngay trong Lua script dựa trên `redis.call('TIME')` hoặc `now_ms`:

```lua
-- KEYS[1] = rate_limit:{user_id}
-- ARGV[1] = capacity (suc chua toi da)
-- ARGV[2] = refill_rate_per_ms (toc do nap moi ms)
-- ARGV[3] = now_ms (timestamp hien tai)
-- ARGV[4] = requested (thuong la 1)

local key = KEYS[1]
local capacity = tonumber(ARGV[1])
local rate = tonumber(ARGV[2])
local now = tonumber(ARGV[3])
local requested = tonumber(ARGV[4])

local data = redis.call("HMGET", key, "tokens", "last_refill")
local tokens = tonumber(data[1])
local last_refill = tonumber(data[2])

if tokens == nil then
  tokens = capacity
  last_refill = now
end

local elapsed = math.max(0, now - last_refill)
tokens = math.min(capacity, tokens + (elapsed * rate))

local allowed = 0
if tokens >= requested then
  tokens = tokens - requested
  allowed = 1
end

redis.call("HMSET", key, "tokens", tokens, "last_refill", now)
local ttl_ms = math.ceil((capacity / rate) * 2)
redis.call("PEXPIRE", key, ttl_ms)

return { allowed, math.floor(tokens) }
```

### Công thức tính toán năng lực chịu tải

Với cấu hình dung lượng thùng chứa $C$ (*capacity*), tốc độ nạp $r$ (token/giây) và lưu lượng đến trung bình $\lambda$:

$$
T_{\text{burst}} = \frac{C}{\max(0, \lambda - r)} \quad (\text{khi } \lambda > r)
$$

---

## Tích hợp vào Spring Boot với `StringRedisTemplate`

```java
@Service
public class RedisRateLimiterService {

    private final StringRedisTemplate redisTemplate;
    private final DefaultRedisScript<List> tokenBucketScript;

    public RedisRateLimiterService(
            StringRedisTemplate redisTemplate,
            DefaultRedisScript<List> tokenBucketScript) {
        this.redisTemplate = redisTemplate;
        this.tokenBucketScript = tokenBucketScript;
    }

    public boolean tryAcquire(String clientId, int capacity, double tokensPerSecond) {
        String key = "rate_limit:" + clientId;
        double ratePerMs = tokensPerSecond / 1000.0;
        long nowMs = System.currentTimeMillis();

        try {
            List<?> result = redisTemplate.execute(
                tokenBucketScript,
                List.of(key),
                String.valueOf(capacity),
                String.valueOf(ratePerMs),
                String.valueOf(nowMs),
                "1"
            );
            return result != null && Long.valueOf(1L).equals(result.get(0));
        } catch (RedisConnectionFailureException ex) {
            // Fail-Open: uu tien tinh san sang thay vi chan nham toan bo user
            return true;
        }
    }
}
```

---

## Đánh đổi & Kinh nghiệm vận hành thực tế

| Thuộc tính | Token Bucket (Redis Lua) | Sliding Window Log | Fixed Window Counter |
| :--- | :--- | :--- | :--- |
| Hỗ trợ Burst (tăng đột biến ngắn) | Rất tốt | Hạn chế | Dễ bị tràn 2x ở ranh giới phút |
| Bộ nhớ mỗi User | Nhỏ ($O(1)$, chỉ 2 field Hash) | Cao ($O(N)$ timestamp) | Nhỏ ($O(1)$) |
| Chống Race Condition | Tuyệt đối với `EVALSHA` | Tuyệt đối nếu dùng Lua | `INCR` nguyên tử |

> [!TIP]
> **Fail-Open hay Fail-Closed?** Với các endpoint thương mại hoặc API công khai thông thường, nên chọn **Fail-Open** kết hợp Circuit Breaker ngắn khi Redis timeout để tránh biến sự cố cache thành sập toàn bộ API Gateway. Ngược lại, với endpoint OTP hoặc thanh toán nhạy cảm, hãy **Fail-Closed** hoặc fallback về bộ đếm cục bộ (*local Resilience4j RateLimiter*).
