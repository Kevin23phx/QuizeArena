import { model, Schema, type InferSchemaType } from 'mongoose';

const ROLE_REQUEST_STATUSES = ['pending', 'approved', 'rejected'] as const;
export type RoleRequestStatus = (typeof ROLE_REQUEST_STATUSES)[number];

const roleRequestSchema = new Schema(
  {
    userId: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      immutable: true,
    },
    status: {
      type: String,
      enum: ROLE_REQUEST_STATUSES,
      required: true,
      default: 'pending',
    },
    decidedAt: {
      type: Date,
      default: null,
    },
    decidedBy: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
  },
  {
    timestamps: true,
    strict: true,
  },
);

// Une seule demande en attente par étudiant, garantie par MongoDB même sous concurrence.
roleRequestSchema.index(
  { userId: 1, status: 1 },
  { unique: true, partialFilterExpression: { status: 'pending' } },
);
roleRequestSchema.index({ status: 1, createdAt: -1 });

export type RoleRequestDocument = InferSchemaType<typeof roleRequestSchema>;

export const RoleRequestModel = model('RoleRequest', roleRequestSchema);
