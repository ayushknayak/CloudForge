import './App.css'
import DemoFailure from './cloudforge-intentional-failure-test.jsx';
const faculty = [
  { name: "Dr. Ananya Sharma", role: "Head of Department" },
  { name: "Dr. Rohan Mehta", role: "Associate Professor" },
  { name: "Dr. Priya Verma", role: "Assistant Professor" },
];

const notices = [
  "Technical workshop registration is open.",
  "Department project exhibition announced.",
  "Upcoming placement preparation seminar.",
];

function App() {
  return (
    <div className="app">
      <header className="navbar">
        <div className="brand">CloudForge | IT Department</div>
        <nav>
          <a href="#home">Home</a>
          <a href="#about">About</a>
          <a href="#faculty">Faculty</a>
          <a href="#notices">Notices</a>
        </nav>
      </header>

      <section className="hero" id="home">
        <div>
          <span className="tag">Department of Information Technology</span>
          <h1>Building the Future Through Technology</h1>
          <p>
            Explore innovation, research, student achievements,
            and technical learning opportunities.
          </p>

<p>Anubhav Chutiya Hai </p>          <a className="primary-btn" href="#about">
            Explore Department
          </a>
        </div>
      </section>

      <main>
        <section id="about" className="section">
          <h2>About Our Department</h2>
          <p>
            Our Information Technology department promotes practical
            learning, research, software development, and innovation.
          </p>
        </section>

        <section id="faculty" className="section">
          <h2>Our Faculty</h2>
          <div className="cards">
            {faculty.map((member) => (
              <div className="card" key={member.name}>
                <div className="avatar">
                  {member.name.split(" ").slice(-1)[0][0]}
                </div>
                <h3>{member.name}</h3>
                <p>{member.role}</p>
              </div>
            ))}
          </div>
        </section>

        <section id="notices" className="section">
          <h2>Latest Notices</h2>
          <div className="notice-list">
            {notices.map((notice, index) => (
              <div className="notice" key={index}>
                <span>0{index + 1}</span>
                <p>{notice}</p>
              </div>
            ))}
          </div>
        </section>
      </main>

      <footer>
        <p>© 2026 CloudForge | DevOps ESE Project</p>
        <p>Powered by React and AWS</p>
      </footer>
    </div>
  );
}

export default App;
