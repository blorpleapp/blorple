import type { Metadata } from 'next';
import { LlamaCppAndroidAppPost } from '@/features/site/views/blog-llama-cpp-android-app';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/llama-cpp-android-app');

export default function Page() {
  return <LlamaCppAndroidAppPost />;
}
