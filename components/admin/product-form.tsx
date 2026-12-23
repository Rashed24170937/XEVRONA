'use client';

import { useState } from 'react';
import Link from 'next/link';
import { saveProduct, updateProductInventory, updateProductVisibility } from '@/app/actions/admin';

type P = { id?: string; name?: string; description?: string | null; price?: number; comparePrice?: number | null; purchaseCost?: number; stock?: number; lowStockThreshold?: number; availabilityLabel?: string; badge?: string | null; featured?: boolean; active?: boolean; categoryId?: string | null; images?: string[]; variants?: { color: string; size: string | null; price: number; stock: number; image: string | null }[] };
type Permissions = { canEdit: boolean; canManageInventory: boolean; canPublish: boolean; canArchive: boolean; canUploadImages: boolean; canManageCost: boolean };

export function ProductForm({ p = {}, categories, error, permissions }: { p?: P; categories: { id: string; name: string }[]; error?: string; permissions: Permissions }) {
  const [images, setImages] = useState<string[]>(p.images || []);
  const [uploading, setUploading] = useState(false);
  const [uploadError, setUploadError] = useState('');
  async function uploadFiles(files: FileList | null) {
    if (!files?.length || !permissions.canUploadImages) return;
    setUploading(true);
    setUploadError('');
    try {
      for (const file of Array.from(files)) {
        const body = new FormData();
        body.set('file', file);
        const response = await fetch('/api/admin/product-images', { method: 'POST', body });
        const result = await response.json();
        if (!response.ok) throw new Error(result.error || 'Image upload failed');
        setImages((current) => [...current, result.url]);
      }
    } catch (e) {
      setUploadError(e instanceof Error ? e.message : 'Image upload failed');
    } finally {
      setUploading(false);
    }
  }
  const canChangeVisibility = p.id ? (p.active ? permissions.canArchive : permissions.canPublish) : permissions.canPublish;
  return (
    <div className="stack">\n    <form action={saveProduct} className="panel form-grid">
      <input type="hidden" name="id" value={p.id || ''} />
      {error && <p className="form-error full">{error}</p>}
      {uploadError && <p className="form-error full">{uploadError}</p>}
      <fieldset disabled={!permissions.canEdit} style={{ display: 'contents', border: 0, padding: 0, margin: 0 }}>
        <label className="full"><span className="lbl">Product name *</span><input className="field" name="name" defaultValue={p.name} required /></label>
        <label><span className="lbl">Price (৳) *</span><input className="field" name="price" type="number" min={1} defaultValue={p.price} required /></label>
        <label><span className="lbl">Previous price (৳) — to show a discount</span><input className="field" name="comparePrice" type="number" min={0} defaultValue={p.comparePrice ?? ''} /></label>
        {permissions.canManageCost && <label><span className="lbl">Purchase cost (৳) — private</span><input className="field" name="purchaseCost" type="number" min={0} step={1} defaultValue={p.purchaseCost ?? 0} required /><small className="muted">Only visible to Super Admin. Used for profit reports.</small></label>}
        <label><span className="lbl">Stock quantity *</span><input className="field" name="stock" type="number" min={0} step={1} defaultValue={p.stock ?? 0} disabled={!permissions.canManageInventory} /></label>
        <label><span className="lbl">Low-stock alert at (units)</span><input className="field" name="lowStockThreshold" type="number" min={0} max={1000000} step={1} defaultValue={p.lowStockThreshold ?? 5} disabled={!permissions.canManageInventory} /><small className="muted">Alert when available stock reaches this level.</small></label>
        <label><span className="lbl">Availability text</span><input className="field" name="availabilityLabel" maxLength={40} defaultValue={p.availabilityLabel || 'Available'} placeholder="Available" /></label>
        <label><span className="lbl">Category</span>
          <select className="field" name="categoryId" defaultValue={p.categoryId || ''}><option value="">— None —</option>{categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</select>
        </label>
        <label><span className="lbl">Badge (e.g. New, Offer)</span><input className="field" name="badge" defaultValue={p.badge || ''} maxLength={20} /></label>
        <div className="checks">
          {!p.id && <label><input type="checkbox" name="active" defaultChecked={false} disabled={!permissions.canPublish} /> Show on site / Publish</label>}
          <label><input type="checkbox" name="featured" defaultChecked={p.featured} /> Featured on homepage</label>
        </div>
        <div className="full">
          <label className="lbl" htmlFor="product-image-upload">Product images</label>
          {permissions.canUploadImages && <input id="product-image-upload" className="field" type="file" accept="image/jpeg,image/png,image/webp,image/avif" multiple disabled={uploading} onChange={(e) => { void uploadFiles(e.target.files); e.currentTarget.value = ''; }} />}
          <small className="muted">JPG, PNG, WebP or AVIF · maximum 8 MB per image. First image is the main product photo.</small>
          {uploading && <p className="muted">Uploading images…</p>}
          <div className="image-preview-grid">{images.map((src, i) => <div key={src} className="image-preview-item"><img src={src} alt={`Product image ${i + 1}`} />{permissions.canUploadImages && <button type="button" className="link-btn danger" onClick={() => setImages((current) => current.filter((_, index) => index !== i))}>Remove</button>}{i === 0 && <small>Main image</small>}</div>)}</div>
          <label className="lbl" htmlFor="product-image-urls">Image URLs (optional, one per line)</label>
          <textarea id="product-image-urls" className="field" name="images" rows={3} value={images.join('\n')} disabled={!permissions.canUploadImages} onChange={(e) => setImages(e.target.value.split('\n').map((s) => s.trim()).filter(Boolean))} placeholder="https://…/photo.jpg" />
        </div>
        <label className="full"><span className="lbl">Description</span><textarea className="field" name="description" rows={6} defaultValue={p.description || ''} /></label>
        <label className="full"><span className="lbl">Colour / Size Variants (optional)</span>
          <textarea className="field" name="variants" rows={6} defaultValue={(p.variants || []).map((v) => [v.color, v.size || '', v.price, v.stock, v.image || ''].join(' | ')).join('\n')} placeholder={'Black | S | 1250 | 20 | https://…/black-s.jpg\nBlack | M | 1250 | 15 | https://…/black-m.jpg\nKhaki | One Size | 1390 | 10 | https://…/khaki.jpg'} />
          <small className="muted">One variant per line: Colour | Size | Price (৳) | Stock | Image URL (optional). Each colour/size combination can have its own price and stock. Leave blank if this product has no variants.</small>
        </label>
      </fieldset>
      <div className="full row-end">
        <Link href="/admin/products" className="button button-outline">Back</Link>
        {permissions.canEdit && <button className="button button-dark" disabled={uploading}>{uploading ? 'Uploading…' : 'Save Product'}</button>}
      </div>
      {!permissions.canEdit && <p className="muted full">You have view-only access to this product.</p>}
    </form>
    {p.id && !permissions.canEdit && permissions.canManageInventory && (
      <form action={updateProductInventory} className="panel stack">
        <input type="hidden" name="id" value={p.id} />
        <label><span className="lbl">Stock quantity</span><input className="field" name="stock" type="number" min={0} max={1000000000} step={1} defaultValue={p.stock ?? 0} required /></label>
        <button className="button button-dark">Update inventory</button>
      </form>
    )}
    {p.id && canChangeVisibility && (
      <form action={updateProductVisibility} className="panel stack">
        <input type="hidden" name="id" value={p.id} />
        <p><b>Product visibility:</b> {p.active ? 'Published' : 'Archived / hidden'}</p>
        {p.active ? (
          permissions.canArchive && <button className="button button-outline" name="active" value="">Archive product</button>
        ) : (
          permissions.canPublish && <button className="button button-dark" name="active" value="on">Publish product</button>
        )}
      </form>
    )}
  </div>
  );
}
