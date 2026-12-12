# Mail on tobias

Tobias runs Dovecot for IMAP and benni for Postfix, OpenDKIM and sender checks.

Both containers use `/var/mail` on tobias. It contains:

- `aliases`: a text file mapping alias addresses to recipients, one per line
- `users.passwd`: a `passwd` file with all the mail users and their (hashed)
  passwords
- `mail.private`: the OpenDKIM signing key, owned by the container's `opendkim`
  user with mode `0600`
- `fullchain.pem` and `privkey.pem` from your TLS certificate
- a `maildir` for every user

Run the commands below from `/var/mail`.

## Adding new users

Generate the password hash interactively, then paste only the `{SCHEME}...` hash
at the `Password hash:` prompt.

```sh
userid=$((1000 + $(wc -l <users.passwd)))
grep $userid users.passwd # double-check that the uid isn't taken
sudo docker exec -it dovecot doveadm pw
printf 'Password hash: '
read -r hash
echo "$username:$hash:$userid:8:,,,:/home/$username:/bin/bash" >> users.passwd
mkdir $username
sudo chown -R $userid:8 $username
sudo docker restart dovecot
```

## Adding new aliases

```sh
echo 'bar@chrissx.de foo@chrissx.de' >> aliases
sudo docker exec benni bash /update-aliases.sh
```

Run the script after adding, changing or removing aliases. Direct local
recipients can also send as their aliases. Catchalls and alias chains do not
grant sending rights.

## Sending mail

Use port 587 with STARTTLS or port 465 with implicit TLS. Both require your
mailbox login. Port 25 is for incoming mail.

Both the envelope sender and the `From` address must be your
`username@chrissx.de` or an alias you may send as.
