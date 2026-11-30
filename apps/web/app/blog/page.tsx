import type {Metadata} from 'next';
import Link from 'next/link';
import {cmsApi} from '../../lib/public-api';
import {PublicSiteShell} from '../public-site-shell';
export const metadata:Metadata={title:'Blog SEO',description:'SEO engineering, backlink analysis, and search visibility guides.'};
export default async function BlogPage(){
 const data=await cmsApi('posts?page=1&limit=20');
 const posts=Array.isArray(data?.items)?data.items:[];
 return <PublicSiteShell><section className="content-page"><div className="eyebrow">KNOWLEDGE BASE</div><h1>SEO research and practical guides.</h1><p className="section-intro">Bài viết được biên tập và xuất bản từ hệ thống CMS của Index Assist.</p>{posts.length?<div className="post-list">{posts.map((post:any)=><article className="panel" key={post.id}><div className="meta">{post.published_at?new Date(post.published_at).toLocaleDateString('vi-VN'):''}</div><h2><Link href={'/blog/'+encodeURIComponent(post.slug)}>{post.title}</Link></h2>{post.excerpt&&<p>{post.excerpt}</p>}<Link href={'/blog/'+encodeURIComponent(post.slug)}>Đọc bài viết →</Link></article>)}</div>:<p className="muted">Chưa có bài viết được xuất bản. Nội dung sẽ xuất hiện tại đây sau khi được duyệt và xuất bản trong CMS.</p>}</section></PublicSiteShell>;
}