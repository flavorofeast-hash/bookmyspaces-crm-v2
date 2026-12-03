import { requireUser } from '@/lib/auth'
import Link from 'next/link'
import { listOpportunities, opportunityCounts, OPP_STATUS, OPP_LABEL, OPP_CLASSIFICATIONS, SEGMENTS } from '@/lib/promo'
import { saveOpportunityAction, opportunityStatusAction } from '../studio-actions'
import { PageHeader, Card, Flash, Empty, Field, Hidden, Reveal } from '@/components/ui'
import { SubmitButton } from '@/components/client'
import { fmtDate } from '@/lib/format'

const YNU: Record<string, string> = { yes: 'Yes', no: 'No', unknown: 'UNKNOWN — check' }
const CLS_STYLE: Record<string, string> = {
  'FREE PROMOTION ALLOWED': 'bg-emerald-50 text-emerald-800 ring-emerald-200', 'ADMIN APPROVAL REQUIRED': 'bg-amber-50 text-amber-800 ring-amber-200',
  'RULES UNKNOWN': 'bg-orange-50 text-orange-800 ring-orange-200', 'PAID PROMOTION ONLY': 'bg-slate-100 text-slate-700 ring-slate-200', 'NOT SUITABLE': 'bg-rose-50 text-rose-800 ring-rose-200',
}
const clsLabel = (c: string) => c[0] + c.slice(1).toLowerCase()
function Cls({ c }: { c: string | null }) {
  return c ? <span className={`inline-block rounded px-1.5 py-0.5 text-[11px] font-medium ring-1 ${CLS_STYLE[c] ?? ''}`}>{clsLabel(c)}</span> : <span className="text-[11px] muted">Not classified</span>
}
const qs = (p: Record<string, string | undefined>) => { const u = new URLSearchParams(); for (const [k, v] of Object.entries(p)) if (v) u.set(k, v); const t = u.toString(); return `/marketing/opportunities${t ? '?' + t : ''}` }
// Search shortcuts open in the user's own browser; the CRM does not scrape any site.
const SEARCHES: [string, string][] = [
  ['Facebook groups: Kolkata rooms / PG / homestay', 'https://www.facebook.com/search/groups/?q=kolkata%20rooms%20homestay'],
  ['Facebook groups: Kolkata birthday & party venues', 'https://www.facebook.com/search/groups/?q=kolkata%20birthday%20party%20venue'],
  ['Facebook groups: Kolkata weddings & events', 'https://www.facebook.com/search/groups/?q=kolkata%20wedding%20events'],
  ['Facebook groups: Mukundapur / Santoshpur / Garia', 'https://www.facebook.com/search/groups/?q=mukundapur%20santoshpur%20garia'],
  ['Facebook groups: Jadavpur / EM Bypass', 'https://www.facebook.com/search/groups/?q=jadavpur%20EM%20bypass'],
  ['Google: free business listing Kolkata', 'https://www.google.com/search?q=free+business+listing+kolkata+homestay'],
  ['Google: free classified ads Kolkata party hall', 'https://www.google.com/search?q=free+classified+ads+kolkata+party+hall'],
]

function OppForm({ o }: { o?: any }) {
  const segs: string[] = o?.segments ?? (o?.segment ? [o.segment] : [])
  return (
    <form action={saveOpportunityAction} className="grid grid-cols-1 sm:grid-cols-2 gap-2">
      {o && <Hidden name="id" value={o.id} />}
      <Field label="Platform"><input name="platform" defaultValue={o?.platform ?? ''} required className="input" placeholder="Facebook group / Directory / Instagram" /></Field>
      <Field label="Group or website name"><input name="name" defaultValue={o?.name ?? ''} required className="input" /></Field>
      <Field label="Web address" className="sm:col-span-2"><input name="url" type="url" defaultValue={o?.url ?? ''} required className="input" placeholder="https://" /></Field>
      <Field label="Location / audience"><input name="audience" defaultValue={o?.audience ?? ''} className="input" /></Field>
      <Field label="Category"><input name="category" defaultValue={o?.category ?? ''} className="input" placeholder="local community, events, directory…" /></Field>
      <Field label="Members / followers (number shown publicly)"><input name="audience_count" inputMode="numeric" defaultValue={o?.audience_count ?? ''} className="input" placeholder="e.g. 16265" /></Field>
      <Field label="Audience size as shown"><input name="audience_size" defaultValue={o?.audience_size ?? ''} className="input" placeholder="e.g. 16,265 members; 6,636 posts last month" /></Field>
      <Field label="Research classification" hint="What the place's own rules say — separate from the CRM status."><select name="classification" defaultValue={o?.classification ?? ''} className="input"><option value="">Not classified</option>{OPP_CLASSIFICATIONS.map((c) => <option key={c} value={c}>{clsLabel(c)}</option>)}</select></Field>
      <Field label="Evidence link (page the rules were read from)"><input name="evidence_url" type="url" defaultValue={o?.evidence_url ?? ''} className="input" placeholder="https://…/about" /></Field>
      <Field label="Free posting allowed?"><select name="free_posting" defaultValue={o?.free_posting ?? 'unknown'} className="input"><option value="unknown">Unknown — must check</option><option value="yes">Yes (rules checked)</option><option value="no">No</option></select></Field>
      <Field label="Membership / admin approval needed?"><select name="membership_required" defaultValue={o?.membership_required ?? 'unknown'} className="input"><option value="unknown">Unknown</option><option value="yes">Yes</option><option value="no">No</option></select></Field>
      <Field label="Posting rules / evidence (as published by the site or group)" className="sm:col-span-2"><textarea name="rules" defaultValue={o?.rules ?? ''} rows={3} className="input" /></Field>
      <fieldset className="sm:col-span-2"><legend className="label">Target customer segments</legend>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-x-3 text-sm">{Object.entries(SEGMENTS).map(([k, g]) => (
          <label key={k} className="flex items-center gap-2"><input type="checkbox" name="segments" value={k} defaultChecked={segs.includes(k)} /> {g.label}</label>))}</div>
      </fieldset>
      <Field label="Campaign recommendation" className="sm:col-span-2"><input name="campaign_recommendation" defaultValue={o?.campaign_recommendation ?? ''} className="input" placeholder="e.g. Haldi on the rooftop — reel" /></Field>
      <Field label="Post frequency"><input name="post_frequency" defaultValue={o?.post_frequency ?? ''} className="input" placeholder="e.g. once a month, as group rules allow" /></Field>
      <Field label="Fit score (1 = weak, 3 = strong)"><select name="fit_score" defaultValue={o?.fit_score ?? ''} className="input"><option value="">—</option><option value="3">3 — strong</option><option value="2">2 — medium</option><option value="1">1 — weak</option></select></Field>
      <Field label="Last checked"><input name="last_checked" type="date" defaultValue={o?.last_checked ? new Date(o.last_checked).toISOString().slice(0, 10) : ''} className="input" /></Field>
      <Field label="CRM status"><select name="status" defaultValue={o?.status ?? 'new'} className="input">{OPP_STATUS.map((s) => <option key={s} value={s}>{OPP_LABEL[s]}</option>)}</select></Field>
      <Field label="Notes" className="sm:col-span-2"><input name="notes" defaultValue={o?.notes ?? ''} className="input" /></Field>
      <div><SubmitButton className="btn-secondary">{o ? 'Save' : 'Add'}</SubmitButton></div>
    </form>
  )
}

export default async function OpportunitiesPage(props: { searchParams: Promise<{ ok?: string; err?: string; status?: string; cls?: string; segment?: string }> }) {
  await requireUser()
  const sp = await props.searchParams
  const f = {
    status: sp.status && (OPP_STATUS as readonly string[]).includes(sp.status) ? sp.status : undefined,
    classification: sp.cls && (OPP_CLASSIFICATIONS as readonly string[]).includes(sp.cls) ? sp.cls : undefined,
    segment: sp.segment && SEGMENTS[sp.segment] ? sp.segment : undefined,
  }
  const [list, counts] = await Promise.all([listOpportunities(f), opportunityCounts()])
  const byCls = (c: string | null) => counts.filter((x) => x.classification === c).reduce((a, x) => a + x.n, 0)
  const bySt = (st: string) => counts.filter((x) => x.status === st).reduce((a, x) => a + x.n, 0)
  const total = counts.reduce((a, x) => a + x.n, 0)
  const here = qs({ status: f.status, cls: f.classification, segment: f.segment })
  const chip = (on: boolean) => on ? 'btn-primary btn-sm' : 'btn-secondary btn-sm'
  return (
    <>
      <PageHeader title="Marketing opportunities" subtitle={<><Link href="/marketing" className="link">← Marketing</Link> · Free groups, pages and directories, researched by hand. Nothing is joined or posted automatically.</>} />
      <Flash ok={sp.ok} err={sp.err} />
      <div className="space-y-4">
        <div className="space-y-3">
          <Card>
            <div className="space-y-2 text-sm">
              <div className="flex flex-wrap items-center gap-2"><span className="text-xs muted w-28">Research</span>
                <Link href={qs({ status: f.status, segment: f.segment })} className={chip(!f.classification)}>All ({total})</Link>
                {OPP_CLASSIFICATIONS.map((c) => <Link key={c} href={qs({ status: f.status, cls: c, segment: f.segment })} className={chip(f.classification === c)}>{clsLabel(c)} ({byCls(c)})</Link>)}
                {byCls(null) > 0 && <span className="text-xs muted">Not classified: {byCls(null)}</span>}</div>
              <div className="flex flex-wrap items-center gap-2"><span className="text-xs muted w-28">CRM status</span>
                <Link href={qs({ cls: f.classification, segment: f.segment })} className={chip(!f.status)}>All</Link>
                {OPP_STATUS.map((st) => <Link key={st} href={qs({ status: st, cls: f.classification, segment: f.segment })} className={chip(f.status === st)}>{OPP_LABEL[st]} ({bySt(st)})</Link>)}</div>
              <div className="flex flex-wrap items-center gap-2"><span className="text-xs muted w-28">Segment</span>
                <Link href={qs({ status: f.status, cls: f.classification })} className={chip(!f.segment)}>All</Link>
                {Object.entries(SEGMENTS).map(([k, g]) => <Link key={k} href={qs({ status: f.status, cls: f.classification, segment: k })} className={chip(f.segment === k)}>{g.label}</Link>)}</div>
            </div>
          </Card>
          {list.length === 0 ? <Card><Empty>Nothing here yet.</Empty></Card> : (
            <Card pad={false}><div className="overflow-x-auto"><table className="w-full text-sm">
              <thead><tr className="text-left text-xs muted"><th className="px-3 py-2">Platform</th><th className="px-2">Community / group</th><th className="px-2">Target audience</th><th className="px-2">Campaign recommendation</th><th className="px-2">Research &amp; posting rules</th><th className="px-3">CRM status</th></tr></thead>
              <tbody className="divide-y divide-slate-100 align-top">{list.map((o) => {
                const segs: string[] = o.segments ?? (o.segment ? [o.segment] : [])
                return (
                <tr key={o.id} data-opp={o.id}>
                  <td className="px-3 py-2 whitespace-nowrap">{o.platform}</td>
                  <td className="px-2 py-2 min-w-[11rem]"><a href={o.url} target="_blank" rel="noopener noreferrer" className="link">{o.name}</a>
                    {o.audience_size && <div className="text-xs muted">{o.audience_size}</div>}
                    {o.fit_score && <div className="text-[11px] muted">Fit {o.fit_score}/3</div>}</td>
                  <td className="px-2 py-2 min-w-[11rem]"><div className="flex flex-wrap gap-1">{segs.map((k) => <span key={k} className="rounded bg-slate-100 px-1.5 py-0.5 text-[11px]">{SEGMENTS[k]?.label ?? k}</span>)}</div>
                    {o.audience && <div className="text-xs muted mt-1">{o.audience}</div>}</td>
                  <td className="px-2 py-2 min-w-[10rem]">{o.campaign_recommendation || '—'}{o.post_frequency && <div className="text-xs muted">{o.post_frequency}</div>}</td>
                  <td className="px-2 py-2 text-xs min-w-[13rem]"><Cls c={o.classification} />
                    <div className="mt-1">Free posting: <b className={o.free_posting === 'unknown' ? 'text-amber-700' : ''}>{YNU[o.free_posting]}</b> · membership {YNU[o.membership_required].toLowerCase()}</div>
                    <div className="muted">checked {o.last_checked ? fmtDate(o.last_checked) : 'never'}{o.evidence_url && <> · <a href={o.evidence_url} target="_blank" rel="noopener noreferrer" className="link">evidence</a></>}</div>
                    {o.rules && <details className="mt-1"><summary className="cursor-pointer link">Rules / evidence</summary><div className="whitespace-pre-wrap bg-slate-50 rounded p-1 mt-1 max-w-xs">{o.rules}</div></details>}</td>
                  <td className="px-3 py-2 min-w-[12rem]">
                    <form action={opportunityStatusAction} className="flex gap-1"><Hidden name="id" value={o.id} /><Hidden name="back" value={here} />
                      <select name="status" defaultValue={o.status} className="input py-1 text-xs">{OPP_STATUS.map((s) => <option key={s} value={s}>{OPP_LABEL[s]}</option>)}</select><SubmitButton className="btn-secondary btn-sm">Save</SubmitButton></form>
                    <div className="mt-1"><Reveal label="Edit"><OppForm o={o} /></Reveal></div>
                  </td>
                </tr>)
              })}</tbody></table></div></Card>)}
        </div>
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
          <Card title="Add a place" className="lg:col-span-2"><OppForm /></Card>
          <Card title="Find more (opens in your browser)">
            <ul className="space-y-1.5 text-sm">{SEARCHES.map(([l, h]) => <li key={h}><a href={h} target="_blank" rel="noopener noreferrer" className="link">{l}</a></li>)}</ul>
            <p className="text-xs muted mt-2">Join groups with your own account, read the group rules, and add the group here. Mark free posting as UNKNOWN until you have read the rules. Never post where promotion is not allowed, and never send bulk messages.</p>
          </Card>
        </div>
      </div>
    </>
  )
}
