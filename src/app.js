import { createServer } from 'node:http';

export function createApp() {
  return createServer((request, response) => {
    response.setHeader('Content-Type', 'application/json; charset=utf-8');

    if (request.method !== 'GET') {
      response.writeHead(405, { Allow: 'GET' });
      response.end(JSON.stringify({ error: 'Méthode non autorisée' }));
      return;
    }

    if (request.url === '/') {
      response.writeHead(200);
      response.end(JSON.stringify({ message: 'Application CI/CD opérationnelle' }));
      return;
    }

    if (request.url === '/health') {
      response.writeHead(200);
      response.end(JSON.stringify({ status: 'ok' }));
      return;
    }

    response.writeHead(404);
    response.end(JSON.stringify({ error: 'Page introuvable' }));
  });
}