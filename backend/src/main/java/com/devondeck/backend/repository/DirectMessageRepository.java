package com.devondeck.backend.repository;

import com.devondeck.backend.entity.DirectMessage;
import java.util.List;
import org.springframework.data.jpa.repository.*;

public interface DirectMessageRepository extends JpaRepository<DirectMessage, Long> {
    interface Contact {
        Long getId();
        String getName();
        String getPreview();
    }

    @Query(value = """
        select u.id, coalesce(nullif(concat_ws(' · ',nullif(trim(concat_ws(' ',u.first_name,u.last_name)),''),
                   nullif(trim(r.company_name),'')),''), concat('Account ',u.id)) as name,
               left(latest.content,100) as preview
        from users u left join recruiter_profiles r on r.user_id=u.id
        left join lateral (
            select m.id,m.content from direct_messages m
            where (m.sender_id=:me and m.recipient_id=u.id) or (m.sender_id=u.id and m.recipient_id=:me)
            order by m.id desc limit 1
        ) latest on true
        where u.role in (:roles) and u.id<>:me order by latest.id desc nulls last, name, u.id
        """, nativeQuery = true)
    List<Contact> contacts(long me, List<String> roles);

    @Query("""
        select m from DirectMessage m where (m.sender.id=:me and m.recipient.id=:peer)
        or (m.sender.id=:peer and m.recipient.id=:me) order by m.id
        """)
    List<DirectMessage> conversation(long me, long peer);
}
