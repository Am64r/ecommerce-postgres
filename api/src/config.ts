import { z } from "zod";
import dotenv from "dotenv";

// Load .env file from the project root (one level up from api/).
dotenv.config({ path: "../.env" });

// Why Zod for env validation?
//   - process.env values are always `string | undefined`. No runtime type safety.
//   - Zod validates at startup and gives you a typed object. If DATABASE_URL is
//     missing, the app crashes immediately with a clear error — not 10 minutes
//     later when the first query runs.

const envSchema = z.object({
  DATABASE_URL: z.string().url(),
  PORT: z.coerce.number().default(3000),
});

// .parse() throws a ZodError if validation fails — your app won't start with bad config.
export const env = envSchema.parse(process.env);
