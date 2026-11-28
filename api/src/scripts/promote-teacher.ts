import { connectToDatabase, disconnectFromDatabase } from '../config/database.js';
import { UserModel } from '../features/auth/user.model.js';

async function main(): Promise<void> {
  const emailArg = process.argv[2]?.trim().toLowerCase();
  if (!emailArg) {
    console.error('Usage: npm run promote-teacher -- <email>');
    process.exitCode = 1;
    return;
  }

  await connectToDatabase();
  try {
    const user = await UserModel.findOne({ email: emailArg });
    if (!user) {
      console.error(`No user found with email: ${emailArg}`);
      process.exitCode = 1;
      return;
    }

    if (user.role === 'admin') {
      console.error(`Refused: administrator accounts cannot be modified.`);
      process.exitCode = 1;
      return;
    }

    if (user.role === 'teacher') {
      console.info(`User ${user.email} already has role "teacher".`);
      return;
    }

    user.role = 'teacher';
    await user.save();
    console.info(`Promoted ${user.email} (id: ${user.id}) to role "teacher".`);
  } finally {
    await disconnectFromDatabase();
  }
}

main().catch((error: unknown) => {
  console.error('Failed to promote user:', error);
  process.exit(1);
});
