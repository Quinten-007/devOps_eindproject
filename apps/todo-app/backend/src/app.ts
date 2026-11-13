import type { Express, Request, Response } from "express";
import express from "express";
import { todoRouter } from "./routes/todos_router.js";

const hostname: string = process.env.HOST ?? "0.0.0.0";
const port: number = Number(process.env.PORT ?? 3000);

const app: Express = express();
app.use(express.json());

app.get("/health", (req: Request, res: Response) => {
  res.status(200).send("ok");
});

app.use(todoRouter);

app.use((req: Request, res: Response) => {
  res.status(404).send("API not found");
});

app.listen(port, hostname, () => {
  console.log(`server listening on http://${hostname}:${port}`);
});
