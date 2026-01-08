"""
Support ticket model for user-submitted support requests.

This model stores a short title, detailed description and an optional
attachment. Tickets are linked to authenticated users (counsellors or users)
and timestamped. The backend will send an email to soulsupport@iit.org.in
when a ticket is created.
"""
from django.contrib.auth.models import User
from django.db import models

class SupportTicket(models.Model):
    STATUS_OPEN = "open"
    STATUS_CLOSED = "closed"
    STATUS_CHOICES = [
        (STATUS_OPEN, "Open"),
        (STATUS_CLOSED, "Closed"),
    ]

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="support_tickets",
        help_text="User who submitted the ticket",
    )
    title = models.CharField(max_length=255, help_text="Short problem title")
    description = models.TextField(help_text="Detailed problem description")
    attachment = models.FileField(
        upload_to="support_attachments/",
        null=True,
        blank=True,
        help_text="Optional attachment (screenshots, logs, etc.)",
    )
    status = models.CharField(
        max_length=20, choices=STATUS_CHOICES, default=STATUS_OPEN
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ("-created_at", "-id")
        verbose_name = "Support Ticket"
        verbose_name_plural = "Support Tickets"

    def __str__(self) -> str:
        return f"SupportTicket#{self.id} - {self.title} ({self.user.username})"
