import type { Metadata } from 'next';
import { NpxMcpServerAndroidPost } from '@/features/site/views/blog-npx-mcp-server-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/npx-mcp-server-android');

export default function Page() {
  return <NpxMcpServerAndroidPost />;
}
