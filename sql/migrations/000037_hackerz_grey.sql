-- +goose up

-- Hackerz were white (FFFFFF), the colour of players without a team, so on the
-- radar and in the chat a hacker could not be told from a teamless player.
-- They move to grey, a colour no other team uses. Real zones owned by hackers
-- follow it (RedrawRealZones in real.pwn).
--
-- Keep the hex digits upper case: HexToInt() in team.pwn only parses those.
UPDATE "teams" SET "color" = '808080AA' WHERE "id" = 8;

-- +goose Down
UPDATE "teams" SET "color" = 'FFFFFFAA' WHERE "id" = 8;
