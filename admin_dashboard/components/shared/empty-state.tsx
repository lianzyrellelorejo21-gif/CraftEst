export default function EmptyState({ message }: { message: string }) {
  return <div className="rounded border border-dashed p-6 text-sm text-slate-500">{message}</div>
}
