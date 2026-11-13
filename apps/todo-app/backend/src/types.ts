import type { RowDataPacket } from "mysql2";

export interface Todo extends RowDataPacket {
  id: number;
  title: string;
  completed: boolean;
  created_at?: Date;
}
