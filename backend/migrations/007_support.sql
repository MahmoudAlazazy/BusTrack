-- Support is a conversation between one user and the fleet operator. It is
-- modelled like the chat threads so the console answers it in the same place,
-- but the other side is the operator rather than a driver.
create table if not exists wasalni.support_threads (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references wasalni.users(id) on delete cascade,
  status text not null default 'open' check (status in ('open', 'closed')),
  created_at timestamptz not null default now(),
  last_message_at timestamptz,
  unique (user_id)
);
create table if not exists wasalni.support_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references wasalni.support_threads(id) on delete cascade,
  sender_id uuid not null references wasalni.users(id) on delete cascade,
  body text not null,
  sent_at timestamptz not null default now(),
  read_at timestamptz
);
create index if not exists support_messages_thread_idx on wasalni.support_messages (thread_id, sent_at);
