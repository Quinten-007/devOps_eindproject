import "./style.css";
import type { Todo } from "./types";

const API_URL = "http://localhost:3000/todos";

async function fetchTodos() {
  const res = await fetch(API_URL);
  const todos: Todo[] = await res.json();

  const table = document.querySelector<HTMLTableElement>("#todos")!;
  table.innerHTML = "";

  todos.forEach((todo) => {
    const row = document.createElement("tr");
    if (todo.completed) row.classList.add("done");

    const titleTd = document.createElement("td");
    titleTd.innerText = todo.title;

    const actionsTd = document.createElement("td");
    actionsTd.className = "actions";

    const toggleBtn = document.createElement("button");
    toggleBtn.innerText = todo.completed ? "Heropen" : "Vink af";
    toggleBtn.className = "btn-toggle";
    toggleBtn.onclick = () => toggleTodo(todo);

    const deleteBtn = document.createElement("button");
    deleteBtn.innerText = "Verwijder";
    deleteBtn.className = "btn-delete";
    deleteBtn.onclick = () => deleteTodo(todo.id);

    actionsTd.append(toggleBtn, deleteBtn);
    row.append(titleTd, actionsTd);
    table.appendChild(row);
  });
}

async function toggleTodo(todo: Todo) {
  await fetch(`${API_URL}/${todo.id}`, {
    method: "PUT",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      title: todo.title,
      completed: !todo.completed,
    }),
  });
  fetchTodos();
}

async function deleteTodo(id: number) {
  await fetch(`${API_URL}/${id}`, {
    method: "DELETE",
  });
  fetchTodos();
}

const form = document.querySelector<HTMLFormElement>("#todosform")!;

form.onsubmit = async (event) => {
  event.preventDefault();

  const data = new FormData(form);
  const title = data.get("title");

  const response = await fetch(API_URL, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      title: title,
      completed: false,
    }),
  });

  if (response.ok) {
    form.reset();
    fetchTodos();
  }
};

fetchTodos();
/*npm run dev */
