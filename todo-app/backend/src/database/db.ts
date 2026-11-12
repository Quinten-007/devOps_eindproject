import type { Connection, ConnectionOptions } from "mysql2/promise";
import mysql from "mysql2/promise";

function requireEnv(name: string): string {
  const value = process.env[name];
  if (!value) {
    throw new Error(`Omgevingsvariabele ${name} ontbreekt`);
  }
  return value;
}

const options: ConnectionOptions = {
  host: requireEnv("DB_HOST"),
  port: Number(process.env.DB_PORT ?? 3306),
  user: requireEnv("DB_USER"),
  password: requireEnv("DB_PASSWORD"),
  database: requireEnv("DB_NAME"),
};

export async function connect(): Promise<Connection> {
  return mysql.createConnection(options);
}
