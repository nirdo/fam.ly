export const MEMBER_COLORS = [
  { value: "pink", label: "Pink" },
  { value: "sun", label: "Sunshine" },
  { value: "mint", label: "Mint" },
  { value: "lilac", label: "Lilac" },
  { value: "sky", label: "Sky" },
  { value: "leopard", label: "Leopard" },
] as const;

export type MemberColor = (typeof MEMBER_COLORS)[number]["value"];

export function memberColorClass(value: string | null | undefined): string {
  const color = MEMBER_COLORS.find((option) => option.value === value)?.value ?? "sun";
  return `member-color-${color}`;
}
