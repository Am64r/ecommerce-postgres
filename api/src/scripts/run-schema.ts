// one-off script so we can use a client instead of a pool

import { Client } from "pg";
import { readFileSync } from "fs";
import { resolve, join } from "path";
import { env } from "../config";


const SQL_DIR = resolve(__dirname, "..", "..", "..", "sql");

const SQL_FILES = ["000_create_database.sql", "001_create_tables.sql"];

async function main() {
    const client = new Client({ connectionString: env.DATABASE_URL });

    try {
        await client.connect();
        console.log("[schema] Connected to database");

        for (const file of SQL_FILES) {
            const filePath = join(SQL_DIR, file);

            // reads the whole file as a strng
            const sql = readFileSync(filePath, "utf-8");

            console.log(`[schema] Running ${file}`);
            await client.query(sql); // executes the sql statement
            console.log(`[schema] ${file} executed successfully`);
        }
    } catch (error) {
        console.error("[schema] Error executing schemas:", error);
    } finally {
        await client.end();
        console.log("[schema] All schemas executed successfully");
    }
    console.log("[schema] Disconnected from database");
}

main().catch(console.error);

