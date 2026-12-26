export const roleNames = {
  admin: "Admin",
  bank_staff: "Bank staff",
};

export type Role = keyof typeof roleNames;
