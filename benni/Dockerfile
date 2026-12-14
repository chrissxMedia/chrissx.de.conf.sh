FROM ubuntu:latest
ENV DEBIAN_FRONTEND=noninteractive

RUN apt update && apt upgrade -y && apt autoremove -y
RUN apt install -y postfix opendkim python3-milter

RUN service postfix stop
RUN service opendkim stop

COPY start.sh /start.sh
COPY sender-check.py /sender-check.py
COPY update-aliases.sh /update-aliases.sh
CMD ["sh", "/start.sh"]
