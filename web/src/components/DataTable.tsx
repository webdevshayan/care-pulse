import type { ReactNode } from 'react';
import styled from '@emotion/styled';
import { tokens } from '../theme/tokens';

export interface Column<T> {
  key: string;
  header: ReactNode;
  render?: (row: T) => ReactNode;
  align?: 'left' | 'right';
  width?: string;
}

export interface DataTableProps<T> {
  columns: Column<T>[];
  rows: T[];
  rowKey: (row: T) => string;
  emptyState?: ReactNode;
  caption?: string;
}

const Wrap = styled.div`
  background: ${tokens.color.card};
  border: 1px solid ${tokens.color.border};
  border-radius: ${tokens.radius.lg}px;
  box-shadow: ${tokens.shadow.card};
  overflow-x: auto;
`;

const TableEl = styled.table`
  width: 100%;
  border-collapse: collapse;
  font-size: ${tokens.type.size.md}px;

  caption {
    text-align: left;
    padding: ${tokens.space.md}px ${tokens.space.lg}px 0;
    font-size: ${tokens.type.size.sm}px;
    color: ${tokens.color.muted};
  }

  th {
    text-align: left;
    padding: ${tokens.space.md}px ${tokens.space.lg}px;
    font-size: ${tokens.type.size.xs}px;
    text-transform: uppercase;
    letter-spacing: 0.06em;
    color: ${tokens.color.muted};
    border-bottom: 1px solid ${tokens.color.border};
    white-space: nowrap;
  }

  td {
    padding: ${tokens.space.md}px ${tokens.space.lg}px;
    border-bottom: 1px solid ${tokens.color.border};
    color: ${tokens.color.ink};
    vertical-align: middle;
  }

  tbody tr:last-child td {
    border-bottom: none;
  }

  tbody tr:hover {
    background: ${tokens.color.surface};
  }
`;

function fallbackCell<T>(row: T, column: Column<T>): ReactNode {
  const raw = (row as unknown as Record<string, unknown>)[column.key];
  if (raw === null || raw === undefined || raw === '') return '—';
  return String(raw);
}

export function DataTable<T>({ columns, rows, rowKey, emptyState, caption }: DataTableProps<T>) {
  if (rows.length === 0 && emptyState) {
    return <>{emptyState}</>;
  }
  return (
    <Wrap>
      <TableEl>
        {caption ? <caption>{caption}</caption> : null}
        <thead>
          <tr>
            {columns.map((column) => (
              <th key={column.key} style={column.width ? { width: column.width } : undefined}>
                {column.header}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={rowKey(row)}>
              {columns.map((column) => (
                <td key={column.key} style={{ textAlign: column.align ?? 'left' }}>
                  {column.render ? column.render(row) : fallbackCell(row, column)}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </TableEl>
    </Wrap>
  );
}
