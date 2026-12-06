import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, errorMessage } from '../api/client';
import type { ModerationStatus, PageResponse, SpecialistProfile } from '../api/types';

const statuses: { value: ModerationStatus; label: string }[] = [
  { value: 'PENDING', label: 'На проверке' },
  { value: 'APPROVED', label: 'Одобренные' },
  { value: 'REJECTED', label: 'Отклонённые' },
];

export function SpecialistsPage() {
  const qc = useQueryClient();
  const [status, setStatus] = useState<ModerationStatus>('PENDING');

  const list = useQuery({
    queryKey: ['admin-specialists', status],
    queryFn: async () =>
      (
        await api.get<PageResponse<SpecialistProfile>>('/admin/specialists', {
          params: { moderationStatus: status, size: 50 },
        })
      ).data,
  });

  const moderate = useMutation({
    mutationFn: async (v: { id: string; decision: 'APPROVED' | 'REJECTED'; comment?: string }) =>
      api.post(`/admin/specialists/${v.id}/moderate`, { decision: v.decision, comment: v.comment }),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-specialists'] }),
  });

  function reject(id: string) {
    const comment = window.prompt('Причина отказа (увидит мастер):');
    if (comment?.trim()) moderate.mutate({ id, decision: 'REJECTED', comment: comment.trim() });
  }

  return (
    <>
      <h2>Мастера</h2>
      <div className="tabs">
        {statuses.map((s) => (
          <button
            key={s.value}
            className={s.value === status ? 'tab active' : 'tab'}
            onClick={() => setStatus(s.value)}
          >
            {s.label}
          </button>
        ))}
      </div>

      {list.isLoading && <p>Загрузка…</p>}
      {list.error && <p className="error">{errorMessage(list.error)}</p>}
      {moderate.error && <p className="error">{errorMessage(moderate.error)}</p>}

      <table>
        <thead>
          <tr>
            <th>Имя</th>
            <th>Опыт, лет</th>
            <th>Документов</th>
            <th />
          </tr>
        </thead>
        <tbody>
          {list.data?.items.map((s) => (
            <tr key={s.userId}>
              <td>{s.fullName}</td>
              <td>{s.experienceYears ?? '—'}</td>
              <td>{s.documents.length}</td>
              <td className="actions">
                {s.moderationStatus === 'PENDING' && (
                  <>
                    <button
                      disabled={moderate.isPending}
                      onClick={() => moderate.mutate({ id: s.userId, decision: 'APPROVED' })}
                    >
                      Одобрить
                    </button>
                    <button className="danger" disabled={moderate.isPending} onClick={() => reject(s.userId)}>
                      Отклонить
                    </button>
                  </>
                )}
              </td>
            </tr>
          ))}
          {list.data && list.data.items.length === 0 && (
            <tr>
              <td colSpan={4}>Пусто</td>
            </tr>
          )}
        </tbody>
      </table>
    </>
  );
}
