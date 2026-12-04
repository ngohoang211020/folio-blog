import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { listMedia } from "@/lib/content-fs";
import { PdfBookReader } from "@/components/pdf/PdfBookReader";

export const dynamic = "force-dynamic";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ filename: string }>;
}): Promise<Metadata> {
  const { filename } = await params;
  const decoded = decodeURIComponent(filename);
  const docs = await listMedia("pdf");
  const match = docs.find((d) => d.filename === decoded);
  return {
    title: match ? `${match.title || match.filename} — Book Reader` : "PDF Reader",
  };
}

export default async function PdfReaderPage({
  params,
}: {
  params: Promise<{ filename: string }>;
}) {
  const { filename } = await params;
  const decoded = decodeURIComponent(filename);
  const docs = await listMedia("pdf");
  const item = docs.find((d) => d.filename === decoded);

  if (!item) {
    notFound();
  }

  return (
    <PdfBookReader
      filename={item.filename}
      title={item.title || item.filename}
      url={item.url}
      category={item.category}
    />
  );
}
