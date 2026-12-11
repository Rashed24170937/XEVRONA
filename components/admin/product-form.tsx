import Link from 'next/link';
import { saveProduct } from '@/app/actions/admin';

type P = { id?: string; name?: string; description?: string | null; price?: number; comparePrice?: number | null; stock?: number; badge?: string | null; featured?: boolean; active?: boolean; categoryId?: string | null; images?: string[] };

export function ProductForm({ p = {}, categories, error }: { p?: P; categories: { id: string; name: string }[]; error?: string }) {
  return (
    <form action={saveProduct} className="panel form-grid">
      <input type="hidden" name="id" value={p.id || ''} />
      {error && <p className="form-error full">{error}</p>}
      <label className="full"><span className="lbl">Product name *</span><input className="field" name="name" defaultValue={p.name} required /></label>
      <label><span className="lbl">Price (৳) *</span><input className="field" name="price" type="number" min={1} defaultValue={p.price} required /></label>
      <label><span className="lbl">Previous price (৳) — to show a discount</span><input className="field" name="comparePrice" type="number" min={0} defaultValue={p.comparePrice ?? ''} /></label>
      <label><span className="lbl">Stock *</span><input className="field" name="stock" type="number" min={0} defaultValue={p.stock ?? 0} required /></label>
      <label><span className="lbl">Category</span>
        <select className="field" name="categoryId" defaultValue={p.categoryId || ''}><option value="">— None —</option>{categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</select>
      </label>
      <label><span className="lbl">Badge (e.g. New, Offer)</span><input className="field" name="badge" defaultValue={p.badge || ''} maxLength={20} /></label>
      <div className="checks">
        <label><input type="checkbox" name="active" defaultChecked={p.active ?? true} /> Show on site</label>
        <label><input type="checkbox" name="featured" defaultChecked={p.featured} /> Featured on homepage</label>
      </div>
      <label className="full"><span className="lbl">Image links (one per line; the first is the main image)</span><textarea className="field" name="images" rows={4} defaultValue={(p.images || []).join('\n')} placeholder="https://…/photo.jpg" /></label>
      <label className="full"><span className="lbl">Description</span><textarea className="field" name="description" rows={6} defaultValue={p.description || ''} /></label>
      <div className="full row-end"><Link href="/admin/products" className="button button-outline">Cancel</Link><button className="button button-dark">Save</button></div>
    </form>
  );
}
