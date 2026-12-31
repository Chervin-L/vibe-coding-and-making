"""Run with streamlit run code/app.py. Use only local inputs."""
from datetime import timedelta

import streamlit as st
import streamlit.components.v1 as components

import market


st.set_page_config(page_title="Aurum · East Asian gold", page_icon="🟨", layout="wide",
                   initial_sidebar_state="collapsed")
st.markdown("""
<style>
[data-testid=stMainBlockContainer]{padding:1rem 1.3rem 2rem;max-width:1580px}
[data-testid=stHeader]{display:none}
[data-testid=stAppViewContainer]{background:#f5f5f0;color:#192f2b}
</style>
""", unsafe_allow_html=True)
if "quotes" not in st.session_state:
    st.session_state.quotes = []

mode = st.radio("Workspace", ["Synthetic demo", "Local research"], horizontal=True)
if mode == "Synthetic demo":
    st.caption("Fictional example. Switch to Local research to import your own observations.")
    st.download_button("Example CSV (synthetic)", market.serialize(market.demo_rows()), "synthetic-example.csv")
    components.html(market.HTML.read_text(encoding="utf-8"), height=1200, scrolling=True)
    st.stop()

st.caption("Add a quote or load a CSV. Save observations to reopen your work later.")
if st.button("Clear local session"):
    st.session_state.quotes = []
    st.session_state.pop("view", None)
    st.session_state.pop("last_rows", None)


with st.expander("Update prices  ·  Import CSV  ·  Save a portable copy", expanded=not st.session_state.quotes):
    st.subheader("Add a daily observation")
    feed = st.radio("Series", ["International spot", "SGE Au99.99", "CCB AU9999"], horizontal=True)
    is_spot = feed.startswith("International")
    is_sge = feed.startswith("SGE")
    limit = market.today(0) - timedelta(days=1) if is_spot else market.today()
    if is_spot:
        while limit.weekday() >= 5:
            limit -= timedelta(days=1)
        latest = max((r["date"] for r in st.session_state.quotes if r["series"] == "xauusd"), default="no observations yet")
        st.caption(f"Last spot date · {latest}. Enter prices in USD per troy ounce.")
    with st.form(feed, clear_on_submit=True):
        day = st.date_input("Trading date", value=limit, max_value=limit)
        pending = {"date": day.isoformat(), "source": "", "series": "xauusd" if is_spot else "sge" if is_sge else "ccb"}
        if is_sge or is_spot:
            fields = ["open", "high", "low", "close"]
            unit = "USD/troy oz" if is_spot else "CNY/g"
            if is_sge:
                pending.update(time="15:30:00")
                fields.append("volume_kg")
            for column, key in zip(st.columns(len(fields)), fields):
                label = "Volume (kg)" if key == "volume_kg" else f"{key.title()} ({unit})"
                pending[key] = column.number_input(label, min_value=0.0, value=None, step=0.01)
        else:
            quote_time = st.text_input("Quote time in China (HH:MM:SS)", placeholder="09:45:00")
            bid, ask = st.columns(2)
            pending.update(time=quote_time.strip(),
                           bid=bid.number_input("Bid · customer sells (CNY/g)", min_value=0.0, value=None, step=0.01),
                           ask=ask.number_input("Ask · customer buys (CNY/g)", min_value=0.0, value=None, step=0.01))
        if st.form_submit_button("Add observation"):
            try:
                if pending["series"] == "ccb" and not pending["time"]:
                    raise ValueError("Enter the time shown on the bank quote.")
                row = market.validate(pending)
                updated = market.merge(st.session_state.quotes, [row])
                if row in updated:
                    st.session_state.quotes = updated
                    st.success(f"Recorded {feed} for {day}.")
                else:
                    st.warning("A later quote for this date is already available.")
            except ValueError as exc:
                st.error(str(exc))
    st.divider()
    st.subheader("Import observations")
    st.download_button("Download empty CSV template", market.serialize([]), "template.csv", mime="text/csv")
    st.caption("Use YYYY-MM-DD and optional HH:MM:SS. Leave source blank or enter an HTTPS reference.")
    upload = st.file_uploader("Daily observations", type=["csv"])
    if st.button("Merge CSV into session", disabled=upload is None):
        try:
            incoming = market.private_rows(upload.getvalue())
            st.session_state.quotes = market.merge(st.session_state.quotes, incoming)
            st.success(f"Validated {len(incoming)} rows. The latest time wins for each series and date.")
        except ValueError as problem:
            st.error(str(problem))

    save_options = st.container()

if not st.session_state.quotes:
    st.info("Import a CSV or add an observation to display the dashboard.")
    st.stop()
if st.session_state.get("last_rows") != st.session_state.quotes:
    with st.spinner("Building dashboard. A complete walk-forward fit may take several minutes…"):
        st.session_state.view = market.render(st.session_state.quotes)
        st.session_state.last_rows = st.session_state.quotes
view = st.session_state.view
with save_options:
    left, right = st.columns(2)
    left.download_button("Save offline HTML", view.encode("utf-8"), "Aurum-local.html",
                         mime="text/html", width="stretch")
    right.download_button("Save observations", market.serialize(st.session_state.quotes),
                          "quotes.csv", mime="text/csv", width="stretch")
components.html(view, height=1200, scrolling=True)
