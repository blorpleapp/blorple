import type { Metadata } from 'next';
import { SillyTavernLorebookAndroidPost } from '@/features/site/views/blog-sillytavern-lorebook-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/sillytavern-lorebook-android');

export default function Page() {
  return <SillyTavernLorebookAndroidPost />;
}
