import test from 'node:test';
import assert from 'node:assert/strict';
import {
  canManageStaffOrders,
  canReadStaffOrders,
  hasMobileStaffPermission,
  type MobileStaffPermissionState,
} from '../lib/mobile-staff-permissions';

const admin = (overrides: Partial<MobileStaffPermissionState> = {}): MobileStaffPermissionState => ({
  role: 'ADMIN',
  ...overrides,
});

test('Admin without order permissions cannot read or manage orders', () => {
  const staff = admin();
  assert.equal(canReadStaffOrders(staff), false);
  assert.equal(canManageStaffOrders(staff), false);
});

test('read-orders permission grants read-only order access', () => {
  const staff = admin({ canReadOrders: true });
  assert.equal(canReadStaffOrders(staff), true);
  assert.equal(canManageStaffOrders(staff), false);
});

test('manage-orders permission also grants order read access', () => {
  const staff = admin({ canManageOrders: true });
  assert.equal(canReadStaffOrders(staff), true);
  assert.equal(canManageStaffOrders(staff), true);
});

test('Super Admin bypasses all granular permissions', () => {
  const staff: MobileStaffPermissionState = { role: 'SUPER_ADMIN' };
  assert.equal(canReadStaffOrders(staff), true);
  assert.equal(canManageStaffOrders(staff), true);
  assert.equal(hasMobileStaffPermission(staff, 'canDeleteProducts'), true);
  assert.equal(hasMobileStaffPermission(staff, 'canManageInventory'), true);
});

test('order permissions do not grant product permissions', () => {
  const staff = admin({ canManageOrders: true });
  assert.equal(hasMobileStaffPermission(staff, 'canReadProducts'), false);
  assert.equal(hasMobileStaffPermission(staff, 'canManageInventory'), false);
});

test('product permissions remain independent', () => {
  const staff = admin({ canCreateProducts: true, canReadProducts: false });
  assert.equal(hasMobileStaffPermission(staff, 'canCreateProducts'), true);
  assert.equal(hasMobileStaffPermission(staff, 'canReadProducts'), false);
});
