import type { Metadata } from 'next';
import { UsageLimitsPost } from '@/features/site/views/blog-usage-limits';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/blog/check-claude-code-codex-usage-limits-android',
);

export default function Page() {
  return <UsageLimitsPost />;
}
