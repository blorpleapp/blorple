import type { Metadata } from 'next';
import { KvCacheQuantizationLlamaCppAndroidPost } from '@/features/site/views/blog-kv-cache-quantization-llama-cpp-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/kv-cache-quantization-llama-cpp-android');

export default function Page() {
  return <KvCacheQuantizationLlamaCppAndroidPost />;
}
