import type { Metadata } from 'next';
import { SupabaseBackupPost } from '@/features/site/views/blog-supabase-backup';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/blog/backup-ai-chats-android-supabase',
);

export default function Page() {
  return <SupabaseBackupPost />;
}
