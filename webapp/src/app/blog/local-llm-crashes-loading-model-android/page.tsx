import type { Metadata } from 'next';
import { LocalLlmCrashesLoadingModelAndroidPost } from '@/features/site/views/blog-local-llm-crashes-loading-model-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/local-llm-crashes-loading-model-android');

export default function Page() {
  return <LocalLlmCrashesLoadingModelAndroidPost />;
}
