# Agents

Practice calling the Alibaba Bailian API from a notebook. Open [LLM_API_Using.ipynb](LLM_API_Using.ipynb) for five cases:

1. Public opinion analysis
2. Weather inquiry (Open-Meteo by default; Google Maps if `GOOGLE_MAPS_API_KEY` is set)
3. Table extraction
4. IT operations (incident handling)
5. Search online

## Run

1. In the Bailian console, create an API key. This notebook expects the Hong Kong region.
2. Set the user environment variable `DASHSCOPE_API_KEY` to that key, then restart the terminal or IDE.
3. Install the notebook dependencies if needed (`dashscope`, and any packages imported in the notebook), then run the cells.

The notebook reads the key from the environment. It does not store the key.
