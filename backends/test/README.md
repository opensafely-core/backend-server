# Test Backend

This is the official test backend for OpenSAFELY. It's deployed and managed by
the OpenSAFELY platform team, and is integrated with jobs.opensafely.org.

It uses the dummy expectations backend, and has no actual patient data
involved at all.

Currently it just implements the execution side, there's no output viewing or
publishing workflow.


## Setting up ssh access

Generate a local ssh key.

```bash
ssh-keygen -t ed25519
```

Accept the default file location (or one of your choice), and enter your passphrase.

You will need to copy the contents of `~/.ssh/id_ed25519.pub`, and submit a PR to
https://github.com/opensafely-core/backend-server/ which adds the contents of
the above public key file to a file `./keys/test/<your github username>` in that
repository.

Ensure your github username is listed in the [developers file](https://github.com/opensafely-core/backend-server/blob/main/developers), as this is the core user account list.

Once this is merged, ask someone who already has access to update the
backend as
described
[here](https://github.com/opensafely-core/backend-server/blob/main/README.md#usage).

Then SSH into the server:

```
ssh <github username>@test.opensafely.org
```

You will be asked to set a password; having done so you will be disconnected from the server and
must SSH in again to actually access it.