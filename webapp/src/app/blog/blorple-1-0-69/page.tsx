import type { Metadata } from 'next';
import { Blorple1069Post } from '@/features/site/views/blog-blorple-1-0-69';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/blorple-1-0-69');

export default function Page() {
  return <Blorple1069Post />;
}
