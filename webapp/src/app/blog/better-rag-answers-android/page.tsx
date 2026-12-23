import type { Metadata } from 'next';
import { BetterRagAnswersAndroidPost } from '@/features/site/views/blog-better-rag-answers-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/better-rag-answers-android');

export default function Page() {
  return <BetterRagAnswersAndroidPost />;
}
