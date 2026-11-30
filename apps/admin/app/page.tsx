'use client';
import {useEffect,useState} from 'react';
import {AdminShell} from './admin-shell';

type Overview=Record<string,number|string>;

export default function AdminEntry(){
 const [data,setData]=useState<Overview|null>(null),[error,setError]=useState('');
 useEffect(()=>{fetch('/api/proxy/admin/overview',{cache:'no-store'}).then(async r=>{const d=await r.json();if(!r.ok)throw new Error(d.message||'Không thể tải dashboard');setData(d);}).catch(e=>setError(e instanceof Error?e.message:'Không thể tải dashboard'));},[]);
 const metrics=[
  ['Active tenants','active_tenants'],
  ['Active users','active_users'],
  ['Projects','projects'],
  ['URLs','urls_total'],
  ['Active URL tasks','url_tasks_active'],
  ['Provider jobs','provider_jobs_active'],
  ['Pending orders','pending_orders'],
  ['New ad inquiries','new_ad_inquiries']
 ];
 return <AdminShell><div className="page-head"><div><div className="eyebrow">INDEX ASSIST / PLATFORM</div><h1>Dashboard</h1><p>Điểm kiểm soát tổng quan cho SaaS, ingestion, provider jobs, billing và quảng cáo.</p></div></div>{error?<div className="notice error">{error}</div>:!data?<div className="notice">Đang tải dashboard…</div>:<><div className="grid-kpi">{metrics.map(([label,key])=><div className="kpi" key={key}><span>{label}</span><strong>{data[key]??'—'}</strong></div>)}</div><section className="section"><div className="panel"><h2>Trạng thái vận hành</h2><p className="muted">Dashboard này đọc dữ liệu qua platform-admin API và giữ nguyên RBAC/RLS ở phía server.</p></div></section></>}</AdminShell>;
}
