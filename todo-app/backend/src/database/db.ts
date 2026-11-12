import type { Connection, ConnectionOptions } from "mysql2/promise";
import mysql from "mysql2/promise";

const options: ConnectionOptions = {
  host: "127.0.0.1",
  port: 3306,
  user: "root",
  password: "root",
  database: "todo_db",
};

let connection: Connection;

export async function connect(): Promise<Connection> {
  try {
    connection = await mysql.createConnection(options);
    return connection;
  } catch (error) {
    throw error;
  }
}
