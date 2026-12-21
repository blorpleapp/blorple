import type { Metadata } from 'next';
import { LocalAi4gbRamPhonePost } from '@/features/site/views/blog-local-ai-4gb-ram-phone';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/local-ai-4gb-ram-phone');

export default function Page() {
  return <LocalAi4gbRamPhonePost />;
}
