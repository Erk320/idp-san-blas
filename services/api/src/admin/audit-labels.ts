import { PrismaService } from '../prisma/prisma.service';
import { dateToDay } from '../common/dates';

const UUID = /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/gi;

/**
 * Nombres legibles para los `target` de la auditoría (`user:<id>`, `song:<id>`…),
 * buscados en lote. Si el objeto ya no existe, no hay nombre.
 */
export async function auditTargetLabels(
  prisma: PrismaService,
  targets: (string | null)[],
): Promise<Map<string, string>> {
  const ids = {
    user: new Set<string>(),
    song: new Set<string>(),
    setlist: new Set<string>(),
    event: new Set<string>(),
    comment: new Set<string>(),
    announcement: new Set<string>(),
  };
  for (const t of targets) {
    const [kind] = (t ?? '').split(':');
    const found = (t ?? '').match(UUID);
    if (!found || !(kind in ids)) continue;
    // `setlist:<original>-><copia>`: interesa la copia (la última).
    ids[kind as keyof typeof ids].add(found[found.length - 1].toLowerCase());
  }
  const [users, songs, setlists, events, comments, announcements] = await Promise.all([
    prisma.user.findMany({ where: { id: { in: [...ids.user] } } }),
    prisma.song.findMany({ where: { id: { in: [...ids.song] } } }),
    prisma.setlist.findMany({ where: { id: { in: [...ids.setlist] } } }),
    prisma.calendarEvent.findMany({ where: { id: { in: [...ids.event] } } }),
    prisma.comment.findMany({ where: { id: { in: [...ids.comment] } } }),
    prisma.announcement.findMany({ where: { id: { in: [...ids.announcement] } } }),
  ]);
  const labels = new Map<string, string>();
  for (const u of users) {
    labels.set(u.id, u.deletedAt ? 'Usuario eliminado' : `${u.displayName} (@${u.username})`);
  }
  for (const s of songs) labels.set(s.id, s.title);
  for (const s of setlists) labels.set(s.id, s.name);
  for (const e of events) labels.set(e.id, `${e.title} · ${dateToDay(e.date)}`);
  for (const c of comments)
    labels.set(c.id, c.body.length > 40 ? `${c.body.slice(0, 40)}…` : c.body);
  for (const a of announcements) labels.set(a.id, a.title);
  return labels;
}

/** Nombre del objeto de un `target`, si se conoce. */
export function labelFor(labels: Map<string, string>, target: string | null): string | null {
  const found = (target ?? '').match(UUID);
  return found ? (labels.get(found[found.length - 1].toLowerCase()) ?? null) : null;
}
