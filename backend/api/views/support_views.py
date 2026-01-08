"""Views for support ticket endpoints.

Provides a simple ListCreateAPIView for authenticated users to submit
support tickets. On create the server will send an email to
soulsupport@iit.org.in with ticket details and attach the uploaded file
if present.
"""
from rest_framework import generics, permissions
from django.core.mail import EmailMessage
from django.conf import settings
from django.template.loader import render_to_string
import logging

from ..models import SupportTicket
from ..serializers import SupportTicketSerializer

logger = logging.getLogger(__name__)


class SupportTicketListCreateView(generics.ListCreateAPIView):
    queryset = SupportTicket.objects.all().order_by('-created_at')
    serializer_class = SupportTicketSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Authenticated users should only see their own tickets
        user = self.request.user
        return SupportTicket.objects.filter(user=user).order_by('-created_at')

    def perform_create(self, serializer):
        # Attach the authenticated user to the ticket
        ticket = serializer.save(user=self.request.user)

        # Prepare email content
        subject = f"[Support] Ticket #{ticket.id} - {ticket.title}"
        context = {
            'ticket': ticket,
            'user': self.request.user,
        }
        # Try to render a simple text body; fallback to manual formatting
        try:
            body = render_to_string('emails/support_ticket.txt', context)
        except Exception:
            body = (
                f"Support ticket created by {self.request.user.username} (id={self.request.user.id})\n\n"
                f"Title: {ticket.title}\n\n"
                f"Description:\n{ticket.description}\n\n"
                f"Ticket ID: {ticket.id}\n"
                f"Created at: {ticket.created_at}\n"
            )

        to_email = getattr(settings, 'SUPPORT_EMAIL', 'soulsupport@iit.org.in')

        try:
            email = EmailMessage(subject=subject, body=body, to=[to_email])

            # Attach file if present
            if ticket.attachment:
                try:
                    ticket.attachment.open('rb')
                    content = ticket.attachment.read()
                    filename = ticket.attachment.name.split('/')[-1]
                    # Attempt to guess content type if available
                    content_type = getattr(ticket.attachment, 'content_type', None)
                    if content_type:
                        email.attach(filename, content, content_type)
                    else:
                        email.attach(filename, content)
                except Exception as e:
                    logger.exception('Failed to attach file to support email: %s', e)
                finally:
                    try:
                        ticket.attachment.close()
                    except Exception:
                        pass

            email.send(fail_silently=False)
            logger.info('Support ticket email sent for ticket id=%s to %s', ticket.id, to_email)
        except Exception as exc:
            # Log the failure but don't roll back the DB save - ticket exists
            logger.exception('Failed to send support ticket email: %s', exc)