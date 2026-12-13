import type { PlaygroundSpec } from "../types";

/** Starts the bar thread first when barFirst is true, to make sure bar really waits for foo. */
function runFooBar(n: number, barFirst: boolean, delayMs = 0): string {
  const startA = `a.start();`;
  const startB = `b.start();`;
  const pause = delayMs > 0 ? `\nThread.sleep(${delayMs});` : "";
  const starts = barFirst ? `${startB}${pause}\n${startA}` : `${startA}${pause}\n${startB}`;
  return `final FooBar fb = new FooBar(${n});
final StringBuffer out = new StringBuffer();
Thread a = new Thread(() -> {
    try { fb.foo(() -> out.append("foo")); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
});
Thread b = new Thread(() -> {
    try { fb.bar(() -> out.append("bar")); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
});
a.setDaemon(true);
b.setDaemon(true);
${starts}
a.join();
b.join();
return out.toString();`;
}

const repeat = (n: number) => `new String(new char[${n}]).replace("\\0", "foobar")`;

const spec: PlaygroundSpec = {
  slug: "lc-print-foobar-alternately",
  className: "FooBar",
  starter: `class FooBar {
    private int n;

    public FooBar(int n) {
        this.n = n;
    }

    public void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            // TODO: wait until it's foo's turn
            // printFoo.run() outputs "foo". Do not change or remove this line.
            printFoo.run();
            // TODO: hand the turn to bar
        }
    }

    public void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            // TODO: wait until it's bar's turn
            // printBar.run() outputs "bar". Do not change or remove this line.
            printBar.run();
            // TODO: hand the turn back to foo
        }
    }
}
`,
  solution: `class FooBar {
    private final int n;
    private final Semaphore fooTurn = new Semaphore(1);
    private final Semaphore barTurn = new Semaphore(0);

    public FooBar(int n) {
        this.n = n;
    }

    public void foo(Runnable printFoo) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            fooTurn.acquire();
            printFoo.run();
            barTurn.release();
        }
    }

    public void bar(Runnable printBar) throws InterruptedException {
        for (int i = 0; i < n; i++) {
            barTurn.acquire();
            printBar.run();
            fooTurn.release();
        }
    }
}
`,
  cases: [
    {
      input: "n = 1",
      run: runFooBar(1, false),
      expected: '"foobar"',
    },
    {
      input: "n = 2",
      run: runFooBar(2, false),
      expected: '"foobarfoobar"',
    },
    {
      input: "n = 1 (bar thread starts first)",
      run: runFooBar(1, true, 50),
      expected: '"foobar"',
    },
    {
      input: "n = 3 (bar thread starts first)",
      run: runFooBar(3, true),
      expected: '"foobarfoobarfoobar"',
    },
    {
      input: "n = 5",
      run: runFooBar(5, false),
      expected: repeat(5),
    },
    {
      input: "n = 5 (foo thread starts 50 ms before bar)",
      run: runFooBar(5, false, 50),
      expected: repeat(5),
    },
    {
      input: "n = 20",
      run: runFooBar(20, true),
      expected: repeat(20),
    },
    {
      input: "n = 1000",
      run: runFooBar(1000, false),
      expected: repeat(1000),
      hidden: true,
      timeoutMs: 6000,
    },
    {
      input: "n = 1000 (bar thread starts first)",
      run: runFooBar(1000, true),
      expected: repeat(1000),
      hidden: true,
      timeoutMs: 6000,
    },
  ],
  hints: [
    "Each thread must block until the other one has printed. What primitive lets one thread signal another that it may proceed?",
    "Think of two 'turn' tokens: one for foo, one for bar. Only one of them should be available at a time, and foo's should be available first.",
    "Two Semaphores: fooTurn starts with 1 permit, barTurn with 0. foo acquires fooTurn, prints, releases barTurn; bar does the mirror image.",
  ],
  walkthrough: [
    {
      title: "Clarify",
      say: "So one thread calls foo and another thread calls bar, each looping n times, and the combined output must be foo bar repeated n times. I can't control which thread starts first, so bar has to wait if it runs early. I also shouldn't change the print calls themselves, just add synchronization around them.",
      noteVi: "Không biết thread nào chạy trước → bar phải chờ foo.",
    },
    {
      title: "Brute force",
      say: "A naive approach is a shared volatile flag and each thread spins in a loop until it's its turn. That's correct with volatile, but busy waiting burns CPU and can be really slow when there are fewer cores than threads. I'd rather have the waiting thread actually block.",
      noteVi: "Spin trên volatile flag: đúng nhưng tốn CPU — nhắc tới rồi bỏ.",
    },
    {
      title: "Key insight",
      say: "This is a strict ping pong between two threads, so I can model it as two turn tokens. Foo needs a token to print and then gives a token to bar, and bar does the reverse. A semaphore is exactly a counter of tokens that blocks when there are none.",
      noteVi: "Hai Semaphore = hai 'lượt'; acquire chặn khi hết permit.",
    },
    {
      title: "Algorithm",
      say: "I create a foo semaphore with one permit and a bar semaphore with zero permits. In each iteration, foo acquires its semaphore, prints, and releases the bar semaphore. Bar acquires the bar semaphore, prints, and releases the foo semaphore. Since only one permit exists in total, the threads strictly alternate starting with foo.",
      code: `fooTurn.acquire();
printFoo.run();
barTurn.release();`,
      noteVi: "fooTurn = 1, barTurn = 0 → foo luôn in trước.",
    },
    {
      title: "Dry run",
      say: "Say n is two and the bar thread starts first. It tries to acquire the bar semaphore, which has zero permits, so it blocks. Foo acquires its permit, prints foo, and releases bar. Bar wakes up, prints bar, and releases foo. Then the same thing happens once more, giving foo bar foo bar.",
      noteVi: "Dù bar chạy trước vẫn bị chặn tới khi foo release.",
    },
    {
      title: "Complexity",
      say: "Each thread does n iterations with constant work per iteration, so the total is O of n time. Space is O of one, just the two semaphores. There's no busy waiting, so blocked threads use no CPU.",
    },
    {
      title: "Edge cases",
      say: "If n is zero, neither loop runs and nothing prints. The thread start order doesn't matter, because the initial permits decide who goes first. Semaphore release and acquire also create a happens before edge, so whatever foo wrote is visible to bar.",
      noteVi: "Semaphore đảm bảo happens-before, không cần volatile thêm.",
    },
    {
      title: "Follow-ups",
      say: "An alternative is synchronized methods with a boolean turn flag, using wait inside a while loop to handle spurious wakeups, plus notify all. Another is a ReentrantLock with two conditions. Related problems are Print in Order, which fits a CountDownLatch, and Building H two O, which needs a barrier as well as semaphores.",
      noteVi: "Cách khác: synchronized + wait/notifyAll (dùng while), hoặc Lock + 2 Condition.",
    },
  ],
};

export default spec;
