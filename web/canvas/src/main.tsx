import '@xyflow/react/dist/style.css';
import './ui/canvas.css';
import { createRoot } from 'react-dom/client';
import { Controller } from './app/controller';
import { App } from './ui/App';

const mountPoint = document.getElementById('app');
if (mountPoint) {
  const controller = new Controller({ window });
  createRoot(mountPoint).render(<App controller={controller} />);
}
