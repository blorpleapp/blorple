import type { Metadata } from 'next';
import { CpuGpuNpuLocalLlmAndroidPost } from '@/features/site/views/blog-cpu-gpu-npu-local-llm-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/cpu-gpu-npu-local-llm-android');

export default function Page() {
  return <CpuGpuNpuLocalLlmAndroidPost />;
}
