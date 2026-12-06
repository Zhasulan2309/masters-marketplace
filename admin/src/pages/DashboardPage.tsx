import { useQuery } from '@tanstack/react-query';
import { api, errorMessage } from '../api/client';
import type { Dashboard } from '../api/types';

const money = new Intl.NumberFormat('ru-KZ', { style: 'currency', currency: 'KZT', maximumFractionDigits: 0 });

export function DashboardPage() {
  const { data, isLoading, error } = useQuery({
    queryKey: ['dashboard'],
    queryFn: async () => (await api.get<Dashboard>('/admin/dashboard')).data,
  });

  if (isLoading) return <p>Загрузка…</p>;
  if (error) return <p className="error">{errorMessage(error)}</p>;
  if (!data) return null;

  const cards: [string, string][] = [
    ['Заявок всего', String(data.ordersTotal)],
    ['Выполнено', String(data.ordersCompleted)],
    ['Оборот (GMV)', money.format(data.gmv)],
    ['Комиссия платформы', money.format(data.commissionEarned)],
    ['Выручка магазина', money.format(data.shopRevenue)],
    ['Маржа магазина', money.format(data.shopMargin)],
    ['Новых пользователей', String(data.newUsers)],
    ['Мастеров на модерации', String(data.pendingSpecialists)],
  ];

  return (
    <>
      <h2>Сводка</h2>
      <div className="grid">
        {cards.map(([label, value]) => (
          <div className="card stat" key={label}>
            <span>{label}</span>
            <strong>{value}</strong>
          </div>
        ))}
      </div>
    </>
  );
}
