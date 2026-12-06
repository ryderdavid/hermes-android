/**
 * Catches an error thrown while its children render, so the owner sees a
 * message and a way back instead of a blank page. "Try again" mounts the
 * children afresh; the document lives in the store, not in the widgets, so
 * nothing the owner did is lost.
 */
import { Component, Fragment, type ReactNode } from 'react';

interface Props {
  /** Told once per failure. Never given the error's text: it may quote the document. */
  onError?: () => void;
  children: ReactNode;
}

interface State {
  failed: boolean;
  attempt: number;
}

export class ErrorBoundary extends Component<Props, State> {
  override state: State = { failed: false, attempt: 0 };

  static getDerivedStateFromError(): Partial<State> {
    return { failed: true };
  }

  override componentDidCatch(): void {
    this.props.onError?.();
  }

  private retry = (): void => {
    this.setState((state) => ({ failed: false, attempt: state.attempt + 1 }));
  };

  override render(): ReactNode {
    if (this.state.failed) {
      return (
        <div className="hc-crash" role="alert" data-testid="render-error">
          <p className="hc-crash-text">The canvas could not be drawn.</p>
          <button type="button" className="hc-btn" onClick={this.retry}>
            Try again
          </button>
        </div>
      );
    }
    return <Fragment key={this.state.attempt}>{this.props.children}</Fragment>;
  }
}
