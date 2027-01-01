# Essays and what a model makes of them

A teacher gets a first mark and one line on each essay. Both are charged, and a person may change the mark.

- Make me a class essay in the package school.
- An essay has a title, a body, a mark, a summary and a state.
- The title is text from 1 to 80 letters.
- The body is text from 1 to 4000 letters.
- The mark is a number from 0 to 10 with 1 decimal places.
- The summary is text from 0 to 200 letters.
- The state is one of new and read.
- A new essay starts with a summary of empty.
- A new essay starts with a state of new.
- I can read an essay. The state becomes read. Call it read.
- I keep a list of essays.
- I can add an essay to the list. I can change an essay in the list.
- The list is kept.
- The newest essay comes first.
- The title of the screen is Essays.
- The screen shows the list of essays.
- The app uses the known API llm from claude with the model claude-haiku-5-5.
- I can ask the llm about an essay. Call it grade.
- The API question of a grade is: How good is this essay, from 0 to 10? Judge the "argument" and not the spelling.
- The API question of a grade sends the title and the body.
- The mark becomes the API response to a grade.
- I can ask the llm about an essay. Call it sum up.
- The API question of a sum up is: What does this essay say, in one line?
- The API question of a sum up sends the body.
- The summary becomes the API response to a sum up.
- When I add an essay I sum up it.
- The app asks the known API at most 40 times a day.
