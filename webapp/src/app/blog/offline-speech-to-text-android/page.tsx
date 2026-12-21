import type { Metadata } from 'next';
import { OfflineSpeechToTextAndroidPost } from '@/features/site/views/blog-offline-speech-to-text-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/offline-speech-to-text-android');

export default function Page() {
  return <OfflineSpeechToTextAndroidPost />;
}
