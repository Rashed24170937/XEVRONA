import Link from 'next/link';
import { Panel } from '@/components/admin/ui';
import { updateMyProfile } from '@/app/actions/profile';
import { ProfilePhoto } from '@/components/admin/profile-photo';

type StaffProfile = { image: string | null; name: string; email: string; role: string; active: boolean; canManageProducts: boolean; createdAt: Date; lastLoginAt: Date | null };

export function ProfilePanel({ staff }: { staff: StaffProfile }) {
  return (
    <div className="stack">
      <Panel title="Personal Information">
        <ProfilePhoto initialImage={staff.image} name={staff.name} />
        <form action={updateMyProfile} className="stack">
          <label><span className="lbl">Display name</span><input className="field" name="name" defaultValue={staff.name} minLength={2} maxLength={80} required /></label>
          <label><span className="lbl">Login email</span><input className="field" value={staff.email} readOnly disabled /></label>
          <p className="muted">To change your login email, use Settings → Login & Password Security and complete email verification.</p>
          <div><button className="button button-dark">Save Profile</button></div>
        </form>
      </Panel>
      <Panel title="Account Information">
        <div className="form-grid">
          <div><span className="lbl">Account role</span><b>{staff.role === 'SUPER_ADMIN' ? 'Super Admin' : 'Admin'}</b></div>
          <div><span className="lbl">Account status</span><b>{staff.active ? 'Active' : 'Disabled'}</b></div>
          <div><span className="lbl">Product management</span><b>{staff.role === 'SUPER_ADMIN' || staff.canManageProducts ? 'Allowed' : 'Not allowed'}</b></div>
          <div><span className="lbl">Member since</span><b>{staff.createdAt.toLocaleDateString('en-GB')}</b></div>
          <div><span className="lbl">Last login</span><b>{staff.lastLoginAt ? staff.lastLoginAt.toLocaleString('en-GB') : 'Not recorded'}</b></div>
        </div>
        <p className="muted">Role, account status and permissions are managed by Super Admin and cannot be changed from this profile.</p>
        <Link className="text-link" href={staff.role === 'SUPER_ADMIN' ? '/super/settings' : '/admin/settings'}>Open Login & Password Security</Link>
      </Panel>
    </div>
  );
}
