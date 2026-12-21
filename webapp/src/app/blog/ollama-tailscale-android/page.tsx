import type { Metadata } from 'next';
import { OllamaTailscaleAndroidPost } from '@/features/site/views/blog-ollama-tailscale-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/ollama-tailscale-android');

export default function Page() {
  return <OllamaTailscaleAndroidPost />;
}
