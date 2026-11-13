import { connect } from "./db.js";
import type { Todo } from "../types.js";
import type { Connection } from "mysql2/promise";

export async function getTodos(): Promise<Todo[]> {
  const conn: Connection = await connect();
  try {
    const [res] = await conn.query<Todo[]>(
      "SELECT * FROM todos ORDER BY created_at DESC",
    );
    return res;
  } catch (error) {
    throw error;
  } finally {
    await conn.end();
  }
}

export async function addTodo(title: string): Promise<void> {
  const conn: Connection = await connect();
  try {
    await conn.query("INSERT INTO todos (title) VALUES (?)", [title]);
  } catch (error) {
    throw error;
  } finally {
    await conn.end();
  }
}

export async function updateTodoStatus(
  id: number,
  completed: boolean,
): Promise<void> {
  const conn: Connection = await connect();
  try {
    await conn.query("UPDATE todos SET completed = ? WHERE id = ?", [
      completed,
      id,
    ]);
  } catch (error) {
    throw error;
  } finally {
    await conn.end();
  }
}

export async function deleteTodo(id: number): Promise<void> {
  const conn: Connection = await connect();
  try {
    await conn.query("DELETE FROM todos WHERE id = ?", [id]);
  } catch (error) {
    throw error;
  } finally {
    await conn.end();
  }
}
