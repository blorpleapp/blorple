import type { Metadata } from 'next';
import { SkillMdLocalAiAndroidPost } from '@/features/site/views/blog-skill-md-local-ai-android';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/skill-md-local-ai-android');

export default function Page() {
  return <SkillMdLocalAiAndroidPost />;
}
