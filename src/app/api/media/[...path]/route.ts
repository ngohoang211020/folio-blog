import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import { Readable } from "node:stream";
import { NextRequest, NextResponse } from "next/server";
import { handleApiError } from "@/lib/api-utils";
import { isCloudflareRuntime } from "@/lib/cf-env";
import {
  deleteMediaFile,
  getMimeType,
  resolveSafeMediaPath,
  updateMediaMeta,
} from "@/lib/content-fs";

function buildStaticMediaRedirect(request: NextRequest, segments: string[]): NextResponse {
  const clean = segments.filter((s) => s && !s.includes("..") && !s.includes("\\"));
  const target = new URL(`/media/${clean.map(encodeURIComponent).join("/")}`, request.url);
  return NextResponse.redirect(target, 302);
}

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function HEAD(
  request: NextRequest,
  { params }: { params: Promise<{ path: string[] }> }
) {
  try {
    const { path: segments } = await params;
    if (isCloudflareRuntime()) {
      return buildStaticMediaRedirect(request, segments);
    }
    const filePath = resolveSafeMediaPath(segments);

    if (!filePath || !fs.existsSync(filePath)) {
      return new NextResponse(null, { status: 404 });
    }

    const stat = await fsp.stat(filePath);
    if (!stat.isFile()) {
      return new NextResponse(null, { status: 404 });
    }

    return new NextResponse(null, {
      status: 200,
      headers: {
        "Accept-Ranges": "bytes",
        "Content-Length": String(stat.size),
        "Content-Type": getMimeType(path.extname(filePath)),
        "Cache-Control": "public, max-age=3600",
      },
    });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function GET(
  request: NextRequest,
  { params }: { params: Promise<{ path: string[] }> }
) {
  try {
    const { path: segments } = await params;
    if (isCloudflareRuntime()) {
      return buildStaticMediaRedirect(request, segments);
    }
    const filePath = resolveSafeMediaPath(segments);

    if (!filePath || !fs.existsSync(filePath)) {
      return NextResponse.json({ error: "Media file not found" }, { status: 404 });
    }

    const stat = await fsp.stat(filePath);
    if (!stat.isFile()) {
      return NextResponse.json({ error: "Media file not found" }, { status: 404 });
    }

    const fileSize = stat.size;
    const contentType = getMimeType(path.extname(filePath));
    const rangeHeader = request.headers.get("range");

    if (rangeHeader) {
      const match = /^bytes=(\d*)-(\d*)$/.exec(rangeHeader.trim());
      if (!match) {
        return new NextResponse(null, {
          status: 416,
          headers: { "Content-Range": `bytes */${fileSize}` },
        });
      }

      const startRaw = match[1];
      const endRaw = match[2];

      let start: number;
      let end: number;

      if (startRaw === "" && endRaw !== "") {
        const suffixLength = Number.parseInt(endRaw, 10);
        start = Math.max(0, fileSize - suffixLength);
        end = fileSize - 1;
      } else {
        start = startRaw ? Number.parseInt(startRaw, 10) : 0;
        end = endRaw ? Number.parseInt(endRaw, 10) : fileSize - 1;
      }

      if (
        Number.isNaN(start) ||
        Number.isNaN(end) ||
        start < 0 ||
        end >= fileSize ||
        start > end
      ) {
        return new NextResponse(null, {
          status: 416,
          headers: { "Content-Range": `bytes */${fileSize}` },
        });
      }

      const chunkSize = end - start + 1;
      const stream = Readable.toWeb(
        fs.createReadStream(filePath, { start, end })
      ) as unknown as ReadableStream<Uint8Array>;

      return new NextResponse(stream, {
        status: 206,
        headers: {
          "Content-Range": `bytes ${start}-${end}/${fileSize}`,
          "Accept-Ranges": "bytes",
          "Content-Length": String(chunkSize),
          "Content-Type": contentType,
          "Cache-Control": "public, max-age=3600",
        },
      });
    }

    const stream = Readable.toWeb(
      fs.createReadStream(filePath)
    ) as unknown as ReadableStream<Uint8Array>;

    return new NextResponse(stream, {
      status: 200,
      headers: {
        "Accept-Ranges": "bytes",
        "Content-Length": String(fileSize),
        "Content-Type": contentType,
        "Cache-Control": "public, max-age=3600",
      },
    });
  } catch (error) {
    return handleApiError(error);
  }
}

export async function PATCH(
  request: NextRequest,
  { params }: { params: Promise<{ path: string[] }> }
) {
  try {
    const { path: segments } = await params;
    const body = (await request.json()) as {
      title?: string;
      category?: string;
      description?: string;
    };
    const updated = await updateMediaMeta(segments, {
      title: typeof body.title === "string" ? body.title : undefined,
      category: typeof body.category === "string" ? body.category : undefined,
      description: typeof body.description === "string" ? body.description : undefined,
    });
    return NextResponse.json(updated);
  } catch (error) {
    return handleApiError(error);
  }
}

export async function DELETE(
  _request: NextRequest,
  { params }: { params: Promise<{ path: string[] }> }
) {
  try {
    const { path: segments } = await params;
    await deleteMediaFile(segments);
    return NextResponse.json({ deleted: true });
  } catch (error) {
    return handleApiError(error);
  }
}
