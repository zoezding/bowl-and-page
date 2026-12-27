import { Component, createRef, type ReactNode } from "react";
import { copyOf, turnPaper, type Copy } from "./turning";

interface Props {
  /** Its style hides the first thing in it while `data-turning` is there. */
  className?: string;
  /**
   * Which part is open, counted from left to right: in the book 0 is the cover, 1 to 6 are the chapters and 7 is
   * the back. In the diary 0 is today, and the days before it are -1, -2 and so on. Missing while nobody knows.
   */
  part?: number;
  /** Draws a part that only goes by. */
  passing: (part: number) => HTMLElement;
  /** The page. */
  children: ReactNode;
}

/**
 * Holds the page, and turns the paper when another part opens.
 *
 * This is the one class in the page, because only a class can look at the old page
 * right before React takes it away.
 */
export class TurningPage extends Component<Props> {
  private readonly stage = createRef<HTMLDivElement>();
  private stop = () => {};

  private page() {
    return this.stage.current!.firstElementChild as HTMLElement;
  }

  override getSnapshotBeforeUpdate({ part }: Props): Copy | null {
    if (part === undefined || this.props.part === undefined || part === this.props.part) return null;
    this.stop();
    return copyOf(this.page());
  }

  override componentDidUpdate(before: Props, _: unknown, copy: Copy | null) {
    if (!copy) return;
    this.stop = turnPaper({
      stage: this.stage.current!,
      page: this.page(),
      from: { part: before.part!, copy },
      to: this.props.part!,
      passing: this.props.passing,
    });
  }

  override componentWillUnmount() {
    this.stop();
  }

  override render() {
    return (
      <div ref={this.stage} className={this.props.className}>
        {this.props.children}
      </div>
    );
  }
}
