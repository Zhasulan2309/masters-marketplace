import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, errorMessage } from '../api/client';
import type { AdminSpecialist, ModerationStatus, PageResponse } from '../api/types';

const statuses: { value: ModerationStatus; label: string }[] = [
  { value: 'PENDING', label: 'На проверке' },
  { value: 'APPROVED', label: 'Одобренные' },
  { value: 'REJECTED', label: 'Отклонённые' },
  { value: 'DRAFT', label: 'Черновики' },
];

const statusLabel: Record<ModerationStatus, string> = {
  DRAFT: 'Черновик',
  PENDING: 'На проверке',
  APPROVED: 'Одобрен',
  REJECTED: 'Отклонён',
};

const money = new Intl.NumberFormat('ru-KZ', { style: 'currency', currency: 'KZT', maximumFractionDigits: 0 });

export function SpecialistsPage() {
  const qc = useQueryClient();
  const [status, setStatus] = useState<ModerationStatus>('PENDING');
  const [openId, setOpenId] = useState<string | null>(null);
  const [docError, setDocError] = useState<string | null>(null);

  const list = useQuery({
    queryKey: ['admin-specialists', status],
    queryFn: async () =>
      (
        await api.get<PageResponse<AdminSpecialist>>('/admin/specialists', {
          params: { moderationStatus: status, size: 50 },
        })
      ).data,
  });

  const moderate = useMutation({
    mutationFn: async (v: { id: string; decision: 'APPROVED' | 'REJECTED'; comment?: string }) =>
      api.post(`/admin/specialists/${v.id}/moderate`, { decision: v.decision, comment: v.comment }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-specialists'] });
      qc.invalidateQueries({ queryKey: ['dashboard'] });
    },
  });

  function reject(id: string) {
    const comment = window.prompt('Причина отказа (увидит мастер):');
    if (comment?.trim()) moderate.mutate({ id, decision: 'REJECTED', comment: comment.trim() });
  }

  // Документы приватные: за временной ссылкой идём на бэк в момент клика.
  // Вкладку открываем сразу, иначе браузер заблокирует всплывающее окно после await.
  async function openDocument(fileId: string) {
    setDocError(null);
    const tab = window.open('', '_blank');
    try {
      const { data } = await api.get<{ url: string }>(`/files/${fileId}/download-url`);
      if (tab) tab.location.href = data.url;
    } catch (e) {
      tab?.close();
      setDocError(errorMessage(e));
    }
  }

  return (
    <>
      <h2>Мастера</h2>
      <div className="tabs">
        {statuses.map((s) => (
          <button
            key={s.value}
            className={s.value === status ? 'tab active' : 'tab'}
            onClick={() => {
              setStatus(s.value);
              setOpenId(null);
            }}
          >
            {s.label}
          </button>
        ))}
      </div>

      {list.isLoading && <p>Загрузка…</p>}
      {list.error && <p className="error">{errorMessage(list.error)}</p>}
      {moderate.error && <p className="error">{errorMessage(moderate.error)}</p>}
      {docError && <p className="error">{docError}</p>}

      <table>
        <thead>
          <tr>
            <th>Имя</th>
            <th>Город</th>
            <th>Специализация</th>
            <th>Опыт</th>
            <th>Статус</th>
            <th />
          </tr>
        </thead>
        <tbody>
          {list.data?.items.map((s) => (
            <SpecialistRow
              key={s.userId}
              s={s}
              expanded={openId === s.userId}
              busy={moderate.isPending}
              onToggle={() => setOpenId(openId === s.userId ? null : s.userId)}
              onApprove={() => moderate.mutate({ id: s.userId, decision: 'APPROVED' })}
              onReject={() => reject(s.userId)}
              onOpenDocument={openDocument}
            />
          ))}
          {list.data && list.data.items.length === 0 && (
            <tr>
              <td colSpan={6}>В этом разделе пусто</td>
            </tr>
          )}
        </tbody>
      </table>
    </>
  );
}

interface RowProps {
  s: AdminSpecialist;
  expanded: boolean;
  busy: boolean;
  onToggle: () => void;
  onApprove: () => void;
  onReject: () => void;
  onOpenDocument: (fileId: string) => void;
}

function SpecialistRow({ s, expanded, busy, onToggle, onApprove, onReject, onOpenDocument }: RowProps) {
  return (
    <>
      <tr className="clickable" onClick={onToggle}>
        <td>{s.fullName}</td>
        <td>{s.cityName}</td>
        <td>{s.categoryNames.join(', ')}</td>
        <td>{s.experienceYears != null ? `${s.experienceYears} лет` : '—'}</td>
        <td>
          <span className={`badge ${s.moderationStatus.toLowerCase()}`}>{statusLabel[s.moderationStatus]}</span>
        </td>
        <td className="actions" onClick={(e) => e.stopPropagation()}>
          {s.moderationStatus === 'PENDING' && (
            <>
              <button disabled={busy} onClick={onApprove}>
                Одобрить
              </button>
              <button className="danger" disabled={busy} onClick={onReject}>
                Отклонить
              </button>
            </>
          )}
        </td>
      </tr>
      {expanded && (
        <tr className="details">
          <td colSpan={6}>
            <dl>
              <dt>Телефон</dt>
              <dd>{s.phone ?? '—'}</dd>
              <dt>Email</dt>
              <dd>{s.email ?? '—'}</dd>
              <dt>Ставка от</dt>
              <dd>{s.hourlyRateFrom != null ? `${money.format(s.hourlyRateFrom)} / час` : '—'}</dd>
              <dt>О себе</dt>
              <dd>{s.bio || '—'}</dd>
              {s.moderationComment && (
                <>
                  <dt>Комментарий модератора</dt>
                  <dd>{s.moderationComment}</dd>
                </>
              )}
              <dt>Документы</dt>
              <dd>
                {s.documents.length === 0 && '—'}
                {s.documents.map((d) => (
                  <button key={d.id} className="doc" onClick={() => onOpenDocument(d.fileId)}>
                    Открыть: {d.docType === 'ID_CARD' ? 'удостоверение' : d.docType === 'CERTIFICATE' ? 'сертификат' : 'документ'}
                  </button>
                ))}
              </dd>
            </dl>
          </td>
        </tr>
      )}
    </>
  );
}
