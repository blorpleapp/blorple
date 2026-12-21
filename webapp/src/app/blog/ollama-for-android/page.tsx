import type { Metadata } from 'next';
import { OllamaForAndroidPost } from '@/features/site/views/blog-ollama-for-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/ollama-for-android');

export default function Page() {
  return <OllamaForAndroidPost />;
}
