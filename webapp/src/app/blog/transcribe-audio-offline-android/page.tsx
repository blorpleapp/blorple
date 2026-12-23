import type { Metadata } from 'next';
import { TranscribeAudioOfflineAndroidPost } from '@/features/site/views/blog-transcribe-audio-offline-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/transcribe-audio-offline-android');

export default function Page() {
  return <TranscribeAudioOfflineAndroidPost />;
}
