import type { Metadata } from 'next';
import { HowMuchStorageLocalLlmAndroidPost } from '@/features/site/views/blog-how-much-storage-local-llm-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/how-much-storage-local-llm-android');

export default function Page() {
  return <HowMuchStorageLocalLlmAndroidPost />;
}
