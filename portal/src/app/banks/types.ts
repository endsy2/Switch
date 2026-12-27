/** Where a bank meets drivers. */
export type Branch = {
  id: string;
  bank_id: string;
  name: string;
  address: string;
  phone: string;
  maps_url: string | null;
  is_active: boolean;
};
