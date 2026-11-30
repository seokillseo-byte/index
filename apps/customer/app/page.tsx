'use client';
import {useEffect,useState} from 'react';
import {CustomerShell} from './customer-shell';

type Summary={subscription?:{plan_name?:string;status?:string;daily_url_quota?:number};usage?:{urls_today?:number;daily_remaining?:number;projects?:number;active_url_tasks?:number;active_provider_jobs?:number}};

export default function CustomerEntry(){
 const [data,setData]=useState<Summary|null>(null),[error,setError]=useState('');
 useEffect(()=>{fetch('/api/proxy/billing/summary',{cache:'no-store'}).then(async r=>{const d=await r.json();if(!r.ok)throw new Error(d.message||'Không thể tải workspace');setData(d);}).catch(e=>setError(e instanceof Error?e.message:'Không thể tải workspace'));},[]);
 const usage=data?.usage;
 return <CustomerShell><div className="page-head"><div><div className="eyebrow">INDEX ASSIST / WORKSPACE</div><h1>Tổng quan</h1><p>Quản lý project, URL ingestion, backlink và kết nối Google/Bing trong workspace của bạn.</p></div></div>{error?<div className="notice error">{error}</div>:!data?<div className="notice">Đang tải workspace…</div>:<><div className="grid"><div className="card metric"><span>Gói hiện tại</span><strong>{data.subscription?.plan_name??'—'}</strong></div><div className="card metric"><span>URL hôm nay</span><strong>{usage?.urls_today??0}</strong></div><div className="card metric"><span>Còn lại hôm nay</span><strong>{usage?.daily_remaining??0}</strong></div><div className="card metric"><span>Projects</span><strong>{usage?.projects??0}</strong></div></div><section className="panel"><h2>Processing</h2><p className="muted">URL tasks đang xử lý: {usage?.active_url_tasks??0} · Provider jobs đang hoạt động: {usage?.active_provider_jobs??0}</p></section></>}</CustomerShell>;
}
