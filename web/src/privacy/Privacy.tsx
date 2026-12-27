import healthData from "../../../content/pages/health-data.html?raw";
import privacyPolicy from "../../../content/pages/privacy-policy.html?raw";
import { useHeading } from "../frame/heading";
import { Top } from "../frame/Top";
import styles from "./Privacy.module.css";

export const PrivacyPolicy = () => <Words title="Privacy policy" html={privacyPolicy} />;
export const HealthData = () => <Words title="Your health data" html={healthData} />;

/** `html` has to be a file of ours, because it goes into the page as it is. */
function Words({ title, html }: { title: string; html: string }) {
  const heading = useHeading(title);

  return (
    <div className={styles.page}>
      <Top />
      <main>
        <h1 ref={heading} tabIndex={-1}>
          {title}
        </h1>
        <div dangerouslySetInnerHTML={{ __html: html }} />
      </main>
    </div>
  );
}
