'use client';

import { useState } from 'react';
import { deleteCategory, saveCategory } from '@/app/actions/admin';

type Category = { id: string; name: string; image: string | null; _count: { products: number } };
type Permissions = { canCreate: boolean; canEdit: boolean; canDelete: boolean; canUploadImages: boolean };

function CategoryEditor({ category, permissions }: { category: Category; permissions: Permissions }) {
  const [image, setImage] = useState(category.image || '');
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState('');

  async function upload(file?: File) {
    if (!file || !permissions.canUploadImages) return;
    setUploading(true);
    setError('');
    try {
      const body = new FormData();
      body.set('file', file);
      const response = await fetch('/api/admin/product-images', { method: 'POST', body });
      const result = await response.json();
      if (!response.ok) throw new Error(result.error || 'Image upload failed');
      setImage(result.url);
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Image upload failed');
    } finally {
      setUploading(false);
    }
  }

  return (
    <div className="panel stack">
      {permissions.canEdit ? (
        <form action={saveCategory} className="stack">
          <input type="hidden" name="id" value={category.id} />
          <label className="lbl">Category name</label>
          <input className="field" name="name" defaultValue={category.name} minLength={2} required />
          <label className="lbl">Category image</label>
          <input type="hidden" name="image" value={image} />
          {permissions.canUploadImages && <input className="field" type="file" accept="image/jpeg,image/png,image/webp,image/avif" disabled={uploading} onChange={(e) => { void upload(e.target.files?.[0]); e.currentTarget.value = ''; }} />}
          <small className="muted">JPG, PNG, WebP or AVIF · maximum 8 MB.</small>
          {image && <div className="image-preview-item"><img src={image} alt={category.name} />{permissions.canUploadImages && <button type="button" className="link-btn danger" onClick={() => setImage('')}>Remove image</button>}</div>}
          {uploading && <p className="muted">Uploading image…</p>}
          {error && <p className="form-error">{error}</p>}
          <div className="row-end"><button className="button button-dark" disabled={uploading}>Save Changes</button></div>
        </form>
      ) : (
        <div className="row"><div>{category.image && <img src={category.image} alt="" width={64} height={64} />}</div><b>{category.name}</b></div>
      )}
      <div className="row-end">
        <small className="muted">{category._count.products} products</small>
        {permissions.canDelete && <form action={deleteCategory}><input type="hidden" name="id" value={category.id} /><button className="link-btn danger">Delete Category</button></form>}
      </div>
    </div>
  );
}

export function CategoryManager({ categories, permissions }: { categories: Category[]; permissions: Permissions }) {
  const [image, setImage] = useState('');
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState('');

  async function upload(file?: File) {
    if (!file || !permissions.canUploadImages) return;
    setUploading(true);
    setError('');
    try {
      const body = new FormData();
      body.set('file', file);
      const response = await fetch('/api/admin/product-images', { method: 'POST', body });
      const result = await response.json();
      if (!response.ok) throw new Error(result.error || 'Image upload failed');
      setImage(result.url);
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Image upload failed');
    } finally {
      setUploading(false);
    }
  }

  return (
    <div className="stack">
      {permissions.canCreate && <section className="panel stack">
        <h2>New Category</h2>
        <form action={saveCategory} className="stack">
          <label className="lbl">Category name *</label>
          <input className="field" name="name" placeholder="Category name" minLength={2} required />
          <label className="lbl">Category image</label>
          <input type="hidden" name="image" value={image} />
          {permissions.canUploadImages && <input className="field" type="file" accept="image/jpeg,image/png,image/webp,image/avif" disabled={uploading} onChange={(e) => { void upload(e.target.files?.[0]); e.currentTarget.value = ''; }} />}
          <small className="muted">JPG, PNG, WebP or AVIF · maximum 8 MB.</small>
          {image && <div className="image-preview-item"><img src={image} alt="Category preview" />{permissions.canUploadImages && <button type="button" className="link-btn danger" onClick={() => setImage('')}>Remove image</button>}</div>}
          {uploading && <p className="muted">Uploading image…</p>}
          {error && <p className="form-error">{error}</p>}
          <button className="button button-dark" disabled={uploading}>Add Category</button>
        </form>
      </section>}
      <section className="stack">
        <h2>All Categories ({categories.length})</h2>
        {categories.map((category) => <CategoryEditor key={category.id} category={category} permissions={permissions} />)}
        {categories.length === 0 && <p className="muted">No categories yet.</p>}
      </section>
    </div>
  );
}
