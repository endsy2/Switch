export const roleNames = {
  admin: "Admin",
  bank_manager: "Bank manager",
  bank_staff: "Bank staff",
};

export type Role = keyof typeof roleNames;
