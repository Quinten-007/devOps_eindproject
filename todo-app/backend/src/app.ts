import type { Express, Request, Response } from "express";
import express from "express";
import cors from "cors";
import { todoRouter } from "./routes/todos_router.js";
import type { CorsOptions } from "cors";

const hostname: string = "127.0.0.1";
const port: number = 3000;
const options: CorsOptions = {
  origin: "http://localhost:5173",
  methods: "GET, PUT, POST, DELETE",
};

const app: Express = express();
app.use(cors(options));
app.use(express.json());
app.use(todoRouter);

app.use((req: Request, res: Response) => {
  res.status(404).send("API not found");
});

app.listen(port, hostname, () => {
  console.log(`server listening on http://${hostname}:${port}`);
});

/*tsx src/app.ts */
