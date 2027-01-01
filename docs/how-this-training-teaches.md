# How this training teaches, and the research behind it

*[Home](../README.md) · [Glossary](glossary.md)*

Every module follows the same pattern because a few study methods have strong evidence behind them and most popular ones don't. This page says which methods the training uses, where each shows up, and the source for each. If a method isn't on this page, the training doesn't rely on it.

The main source is the U.S. Department of Education's practice guide [Organizing Instruction and Study to Improve Student Learning](https://ies.ed.gov/ncee/WWC/PracticeGuide/1) (Institute of Education Sciences, Pashler and others, 2007). It rates each recommendation by the strength of its evidence, so this page quotes those ratings.

## 1. Retrieval practice: answer before you look

**What it is:** pulling an answer out of memory, as on a quiz, instead of rereading.

**Evidence:** the practice guide rates "use quizzes to re-expose students to key content" as **strong evidence**. In a controlled study, students who took a test on a passage remembered more of it a week later than students who reread it ([Roediger and Karpicke, 2006, Psychological Science](https://pubmed.ncbi.nlm.nih.gov/16507066/)). A review of ten common study methods rated practice testing as one of only two with high utility ([Dunlosky and others, 2013, Psychological Science in the Public Interest](https://www.psychologicalscience.org/news/releases/which-study-strategies-make-the-grade.html)).

**Where it is in the training:** every module ends with five self-check questions, with the answers folded away. Answer each one out loud or on paper before you open it. If you already know some Bash, start a module with its self-check and exercise: the attempt is retrieval practice even when you get something wrong.

## 2. Spaced review

**What it is:** coming back to material after a gap, instead of studying it all at once.

**Evidence:** "space learning over time" is the guide's first recommendation (**moderate evidence**). A synthesis of hundreds of experiments found that spacing improves retention, and that the best gap grows with how long you need to remember the material ([Cepeda and others, 2006, Psychological Bulletin](https://pubmed.ncbi.nlm.nih.gov/16719566/)). Dunlosky's review rated distributed practice as the other high-utility method.

**Where it is in the training:** from B2 on, the last self-check question in each module reviews an earlier module. The suggested pace is one module a week, so those reviews come after a gap. After the last module, redo exercises from scratch a few weeks later.

## 3. Worked examples, then a problem of your own

**What it is:** studying a fully solved example, step by step, then solving a similar problem yourself.

**Evidence:** "interleave worked example solutions with problem-solving exercises" is the guide's second recommendation (**moderate evidence**).

**Where it is in the training:** every lesson has at least one worked example, and its exercise right after asks you to solve a similar problem on your own. The reference scripts in [`bin/`](../bin/) are worked examples to read after your own version passes its tests, and to compare against.

## 4. Deep explanatory questions

**What it is:** questions that ask why or how, not just what.

**Evidence:** "ask deep explanatory questions" is rated **strong evidence** in the guide.

**Where it is in the training:** most self-check questions ask you to explain a result, such as why a green build hid a failure or why `set -e` didn't stop a script, not to recall a flag.

## 5. Practice with fast, specific feedback

**What it is:** working on the edge of what you can do, with feedback that tells you exactly what was wrong.

**Evidence, with a caution:** this is the idea behind "deliberate practice", a term from Ericsson, Krampe and Tesch-Römer (1993, Psychological Review). A later meta-analysis found that the amount of deliberate practice explained 26% of the variance in performance for games, 4% in education and less than 1% in professions ([Macnamara, Hambrick and Oswald, 2014, Psychological Science](https://pubmed.ncbi.nlm.nih.gov/24986855/)). So practice hours alone don't make an expert, and a 2019 replication of the original violin study found practice explained about 26% of the variance in skill, against about 48% in the original ([Macnamara and Maitra, 2019, Royal Society Open Science](https://pmc.ncbi.nlm.nih.gov/articles/PMC6731745)). The training uses practice for what it does well, building specific skills with feedback, and the capstone points it at real work.

**Where it is in the training:** every exercise comes with tests that fail until your script is right, and each failure says what was expected and what your script did. ShellCheck gives the same kind of feedback on every line you write.

## What the training avoids

Dunlosky's review rated rereading, highlighting and summarizing as low utility. So the training never asks you to reread a lesson or make notes on it as a way to study. The one rereading it asks for is targeted: after you miss a self-check question, reread that part of the lesson and try the question again.

## A note on pace

There are no time limits. Spacing works because of the gaps between reviews, not the speed of the first pass, so take as long as a module needs.
