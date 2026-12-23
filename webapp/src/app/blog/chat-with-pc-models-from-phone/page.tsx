import type { Metadata } from 'next';
import { ChatWithPcModelsFromPhonePost } from '@/features/site/views/blog-chat-with-pc-models-from-phone';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/chat-with-pc-models-from-phone');

export default function Page() {
  return <ChatWithPcModelsFromPhonePost />;
}
