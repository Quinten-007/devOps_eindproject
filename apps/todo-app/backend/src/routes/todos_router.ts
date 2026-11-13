import type { Router, Request, Response } from "express";
import express from "express";
import {
  getTodos,
  addTodo,
  updateTodoStatus,
  deleteTodo,
} from "../database/queries.js";

export const todoRouter: Router = express.Router();

todoRouter.get("/todos", async (req: Request, res: Response) => {
  try {
    const todos = await getTodos();
    res.status(200).json(todos);
  } catch (error) {
    res.status(500).json(`error: ${error}`);
  }
});

todoRouter.post("/todos", async (req: Request, res: Response) => {
  try {
    const { title } = req.body;
    if (!title) {
      res.status(400).json("Titel is verplicht");
      return;
    }
    await addTodo(title);
    res.status(201).json("Todo toegevoegd!");
  } catch (error) {
    res.status(500).json(`error: ${error}`);
  }
});

todoRouter.put("/todos/:id", async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);
    const { completed } = req.body;
    await updateTodoStatus(id, completed);
    res.status(200).json("Todo status bijgewerkt!");
  } catch (error) {
    res.status(500).json(`error: ${error}`);
  }
});

todoRouter.delete("/todos/:id", async (req: Request, res: Response) => {
  try {
    const id = Number(req.params.id);
    await deleteTodo(id);
    res.status(200).json("Todo verwijderd!");
  } catch (error) {
    res.status(500).json(`error: ${error}`);
  }
});
