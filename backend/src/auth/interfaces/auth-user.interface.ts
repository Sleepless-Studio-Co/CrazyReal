export interface AuthUser {
  id: number;
  email: string;
  username: string;
  avatarUrl?: string | null;
  avatarKey?: string | null;
  isPrivate: boolean;
  notifyGroupMessages?: boolean;
  notifyChallengeReminders?: boolean;
  notifyFriendRequests?: boolean;
  notifyNewChallenges?: boolean;
  isBanned?: boolean;
  banReason?: string | null;
  bannedAt?: Date | null;
  emailVerified?: boolean;
  createdAt: Date;
}

export interface AuthUserWithPassword extends AuthUser {
  password: string | null;
}

export interface ValidatedUser {
  userId: number;
  email: string;
  username: string;
  avatarUrl?: string | null;
  avatarKey?: string | null;
}
